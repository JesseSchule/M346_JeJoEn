#!/usr/bin/env bash
# =============================================================================
# init.sh – Installation des FaceRecognition-Services (Infrastructure as Code)
# Autor:  Johannes
# Datum:  2026-12-09
# Quellen:
#   - https://docs.aws.amazon.com/lambda/latest/dg/with-s3-example.html
#   - https://docs.aws.amazon.com/cli/latest/reference/s3api/put-bucket-notification-configuration.html
#   - https://docs.aws.amazon.com/cli/latest/reference/lambda/wait/function-active-v2.html
#   - https://docs.aws.amazon.com/cli/latest/reference/lambda/add-permission.html
#
# Ziel:   Legt In-Bucket, Out-Bucket, Lambda-Funktion und S3-Trigger an.
#         Das Skript kann beliebig oft ausgeführt werden: Vorhandenes wird
#         erkannt und aktualisiert, nichts wird doppelt angelegt.
# Aufruf: ./scripts/init.sh
# =============================================================================
set -euo pipefail

# In das Repo-Hauptverzeichnis wechseln, egal von wo das Skript gestartet wird
cd "$(dirname "$0")/.."

# Zentrale Konfiguration einlesen (Region, Bucket-Prefixe, Lambda-Name, ...)
# shellcheck source=../config.env
source ./config.env

# Region für alle folgenden aws-Befehle festlegen; Pager ausschalten, damit
# die CLI im Skript nie auf eine Tastatureingabe wartet.
export AWS_DEFAULT_REGION="$AWS_REGION"
export AWS_PAGER=""

# Kleine Hilfsfunktion für Fehlermeldungen
fehler() {
  echo "FEHLER: $*" >&2
  exit 1
}

# -----------------------------------------------------------------------------
# 0. Voraussetzungen prüfen
# -----------------------------------------------------------------------------
for tool in aws zip; do
  command -v "$tool" >/dev/null 2>&1 || fehler "'$tool' ist nicht installiert."
done

# -----------------------------------------------------------------------------
# 1. Account-ID ermitteln und daraus alle Namen ableiten
# -----------------------------------------------------------------------------
echo "==> Prüfe AWS-Zugang ..."
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)" \
  || fehler "Kein AWS-Zugang. Credentials in ~/.aws/credentials aktuell? (Learner Lab gestartet?)"

# Bucket-Namen sind weltweit eindeutig -> Account-ID als Suffix
IN_BUCKET="${IN_BUCKET_PREFIX}-${ACCOUNT_ID}"
OUT_BUCKET="${OUT_BUCKET_PREFIX}-${ACCOUNT_ID}"

# Im Learner Lab dürfen wir keine eigenen IAM-Rollen erstellen -> LabRole nutzen
LAB_ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${LAB_ROLE_NAME}"
LAMBDA_ARN="arn:aws:lambda:${AWS_REGION}:${ACCOUNT_ID}:function:${LAMBDA_NAME}"

# -----------------------------------------------------------------------------
# 2. Buckets erstellen (nur wenn sie noch nicht existieren)
# -----------------------------------------------------------------------------
erstelle_bucket() {
  local bucket="$1"
  if aws s3api head-bucket --bucket "$bucket" 2>/dev/null; then
    echo "    Bucket '$bucket' existiert bereits - übersprungen."
    return
  fi
  echo "    Erstelle Bucket '$bucket' ..."
  if [ "$AWS_REGION" = "us-east-1" ]; then
    # us-east-1 darf KEINE LocationConstraint angeben
    aws s3api create-bucket --bucket "$bucket" >/dev/null
  else
    aws s3api create-bucket --bucket "$bucket" \
      --create-bucket-configuration "LocationConstraint=${AWS_REGION}" >/dev/null
  fi
  aws s3api wait bucket-exists --bucket "$bucket"
}

echo "==> Buckets ..."
erstelle_bucket "$IN_BUCKET"
erstelle_bucket "$OUT_BUCKET"

# -----------------------------------------------------------------------------
# 3. Lambda-Code als ZIP verpacken (in einem Temp-Ordner, nicht im Repo)
# -----------------------------------------------------------------------------
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT          # Temp-Ordner beim Beenden immer aufräumen
ZIP_FILE="${TMP_DIR}/function.zip"
(cd lambda && zip -q "$ZIP_FILE" index.mjs)

# -----------------------------------------------------------------------------
# 4. Lambda-Funktion erstellen bzw. aktualisieren
#    Der Out-Bucket-Name wird als Umgebungsvariable OUT_BUCKET an die Lambda
#    übergeben, damit der Code ihn nicht fest eingetragen haben muss.
# -----------------------------------------------------------------------------
echo "==> Lambda-Funktion ..."
if aws lambda get-function --function-name "$LAMBDA_NAME" >/dev/null 2>&1; then
  echo "    Funktion '$LAMBDA_NAME' existiert - aktualisiere Code und Konfiguration."
  aws lambda update-function-code --function-name "$LAMBDA_NAME" \
    --zip-file "fileb://${ZIP_FILE}" >/dev/null
  # Warten, bis das Code-Update fertig ist (sonst Konflikt beim nächsten Befehl)
  aws lambda wait function-updated-v2 --function-name "$LAMBDA_NAME"
  aws lambda update-function-configuration --function-name "$LAMBDA_NAME" \
    --runtime "$LAMBDA_RUNTIME" --handler "$LAMBDA_HANDLER" --role "$LAB_ROLE_ARN" \
    --timeout 30 --memory-size 256 \
    --environment "Variables={OUT_BUCKET=${OUT_BUCKET}}" >/dev/null
  aws lambda wait function-updated-v2 --function-name "$LAMBDA_NAME"
else
  echo "    Erstelle Funktion '$LAMBDA_NAME' ..."
  aws lambda create-function --function-name "$LAMBDA_NAME" \
    --runtime "$LAMBDA_RUNTIME" --handler "$LAMBDA_HANDLER" --role "$LAB_ROLE_ARN" \
    --timeout 30 --memory-size 256 \
    --environment "Variables={OUT_BUCKET=${OUT_BUCKET}}" \
    --zip-file "fileb://${ZIP_FILE}" >/dev/null
  # Warten, bis die Funktion den Status "Active" hat
  aws lambda wait function-active-v2 --function-name "$LAMBDA_NAME"
fi

# -----------------------------------------------------------------------------
# 5. Berechtigung: S3 (In-Bucket) darf die Lambda aufrufen.
#    Muss VOR dem Trigger gesetzt werden. Eine alte Berechtigung mit gleicher
#    Statement-ID wird zuerst entfernt, damit sie nie doppelt existiert.
# -----------------------------------------------------------------------------
echo "==> Berechtigung S3 -> Lambda ..."
aws lambda remove-permission --function-name "$LAMBDA_NAME" \
  --statement-id "s3-invoke" >/dev/null 2>&1 || true
aws lambda add-permission --function-name "$LAMBDA_NAME" \
  --statement-id "s3-invoke" \
  --action "lambda:InvokeFunction" \
  --principal "s3.amazonaws.com" \
  --source-arn "arn:aws:s3:::${IN_BUCKET}" \
  --source-account "$ACCOUNT_ID" >/dev/null

# -----------------------------------------------------------------------------
# 6. S3-Trigger auf dem In-Bucket: bei jedem neuen .jpg/.jpeg/.png die Lambda
#    starten. Pro Endung ist eine eigene Regel nötig (S3 erlaubt pro Regel nur
#    einen Suffix-Filter). Der Befehl ersetzt die ganze Konfiguration und ist
#    deshalb beliebig oft ausführbar.
# -----------------------------------------------------------------------------
echo "==> S3-Trigger ..."
trigger_regel() {
  # $1 = Id der Regel, $2 = Dateiendung
  printf '{"Id":"%s","LambdaFunctionArn":"%s","Events":["s3:ObjectCreated:*"],"Filter":{"Key":{"FilterRules":[{"Name":"suffix","Value":"%s"}]}}}' \
    "$1" "$LAMBDA_ARN" "$2"
}
NOTIFICATION="{\"LambdaFunctionConfigurations\":[$(trigger_regel trigger-jpg .jpg),$(trigger_regel trigger-jpeg .jpeg),$(trigger_regel trigger-png .png)]}"
aws s3api put-bucket-notification-configuration --bucket "$IN_BUCKET" \
  --notification-configuration "$NOTIFICATION"

# -----------------------------------------------------------------------------
# 7. Namen aller Komponenten ausgeben
# -----------------------------------------------------------------------------
echo
echo "=============================================================="
echo " FaceRecognition ist installiert"
echo "=============================================================="
echo " Region:          ${AWS_REGION}"
echo " In-Bucket:       ${IN_BUCKET}"
echo " Out-Bucket:      ${OUT_BUCKET}"
echo " Lambda-Funktion: ${LAMBDA_NAME} (${LAMBDA_RUNTIME})"
echo " IAM-Rolle:       ${LAB_ROLE_ARN}"
echo " Trigger:         ${IN_BUCKET} (.jpg, .jpeg, .png) -> ${LAMBDA_NAME}"
echo "=============================================================="
