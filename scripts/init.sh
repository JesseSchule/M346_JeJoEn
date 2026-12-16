#!/usr/bin/env bash
# =============================================================================
# init.sh – Installation des FaceRecognition-Services (Infrastructure as Code)
# Autor:  Johannes
# Datum:  2026-12-09, überarbeitet 2026-12-16 (Vereinfachung mit KI-Unterstützung, siehe README)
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

# Bei jedem Fehler sofort abbrechen (-e), nicht gesetzte Variablen als Fehler
# behandeln (-u) und Fehler in Pipes nicht verschlucken (pipefail).
set -euo pipefail

# In das Hauptverzeichnis des Repos wechseln, egal von wo das Skript startet.
cd "$(dirname "$0")/.."

# Einstellungen aus config.env laden (Region, Namen, ...).
# shellcheck source=/dev/null
source ./config.env

# Region für alle aws-Befehle setzen. Der Pager wird abgeschaltet, damit die
# aws-CLI im Skript nie auf eine Tastatureingabe wartet.
export AWS_DEFAULT_REGION="$AWS_REGION"
export AWS_PAGER=""

# -----------------------------------------------------------------------------
# 0. Prüfen, ob die nötigen Programme installiert sind
# -----------------------------------------------------------------------------
for tool in aws zip; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "FEHLER: '$tool' ist nicht installiert." >&2
    exit 1
  fi
done

# -----------------------------------------------------------------------------
# 1. Account-ID holen und daraus alle Namen bauen
# -----------------------------------------------------------------------------
echo "==> Prüfe AWS-Zugang ..."
if ! ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text); then
  echo "FEHLER: Kein AWS-Zugang. Credentials in ~/.aws/credentials aktuell? (Learner Lab gestartet?)" >&2
  exit 1
fi

# Bucket-Namen müssen weltweit eindeutig sein -> Account-ID hinten anhängen.
IN_BUCKET="${IN_BUCKET_PREFIX}-${ACCOUNT_ID}"
OUT_BUCKET="${OUT_BUCKET_PREFIX}-${ACCOUNT_ID}"

# Im Learner Lab dürfen wir keine eigene IAM-Rolle erstellen -> vorhandene LabRole.
LAB_ROLE_ARN="arn:aws:iam::${ACCOUNT_ID}:role/${LAB_ROLE_NAME}"
LAMBDA_ARN="arn:aws:lambda:${AWS_REGION}:${ACCOUNT_ID}:function:${LAMBDA_NAME}"

# -----------------------------------------------------------------------------
# 2. Die beiden Buckets erstellen (nur, wenn es sie noch nicht gibt)
# -----------------------------------------------------------------------------
echo "==> Buckets ..."
for BUCKET in "$IN_BUCKET" "$OUT_BUCKET"; do
  if aws s3api head-bucket --bucket "$BUCKET" 2>/dev/null; then
    echo "    Bucket '$BUCKET' existiert bereits - übersprungen."
  else
    echo "    Erstelle Bucket '$BUCKET' ..."
    if [ "$AWS_REGION" = "us-east-1" ]; then
      # In us-east-1 darf KEINE LocationConstraint angegeben werden.
      aws s3api create-bucket --bucket "$BUCKET" >/dev/null
    else
      aws s3api create-bucket --bucket "$BUCKET" \
        --create-bucket-configuration "LocationConstraint=${AWS_REGION}" >/dev/null
    fi
    # Warten, bis der Bucket wirklich bereit ist.
    aws s3api wait bucket-exists --bucket "$BUCKET"
  fi
done

# -----------------------------------------------------------------------------
# 3. Lambda-Code in eine ZIP-Datei packen (in einem Temp-Ordner, nicht im Repo)
# -----------------------------------------------------------------------------
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT   # Temp-Ordner am Ende immer wieder löschen
ZIP_FILE="${TMP_DIR}/function.zip"
(cd lambda && zip -q "$ZIP_FILE" index.mjs)

# -----------------------------------------------------------------------------
# 4. Lambda-Funktion erstellen oder (falls vorhanden) aktualisieren.
#    Den Namen des Out-Buckets bekommt die Funktion als Umgebungsvariable
#    OUT_BUCKET, damit er nicht fest im Code stehen muss.
# -----------------------------------------------------------------------------
echo "==> Lambda-Funktion ..."
if aws lambda get-function --function-name "$LAMBDA_NAME" >/dev/null 2>&1; then
  # Funktion gibt es schon -> Code und Einstellungen aktualisieren.
  echo "    Funktion '$LAMBDA_NAME' existiert - aktualisiere Code und Konfiguration."
  aws lambda update-function-code --function-name "$LAMBDA_NAME" \
    --zip-file "fileb://${ZIP_FILE}" >/dev/null
  # Nach jedem Update warten, sonst gibt der nächste Befehl einen Konflikt.
  aws lambda wait function-updated-v2 --function-name "$LAMBDA_NAME"
  aws lambda update-function-configuration --function-name "$LAMBDA_NAME" \
    --runtime "$LAMBDA_RUNTIME" --handler "$LAMBDA_HANDLER" --role "$LAB_ROLE_ARN" \
    --timeout 30 --memory-size 256 \
    --environment "Variables={OUT_BUCKET=${OUT_BUCKET}}" >/dev/null
  aws lambda wait function-updated-v2 --function-name "$LAMBDA_NAME"
else
  # Funktion gibt es noch nicht -> neu erstellen.
  echo "    Erstelle Funktion '$LAMBDA_NAME' ..."
  aws lambda create-function --function-name "$LAMBDA_NAME" \
    --runtime "$LAMBDA_RUNTIME" --handler "$LAMBDA_HANDLER" --role "$LAB_ROLE_ARN" \
    --timeout 30 --memory-size 256 \
    --environment "Variables={OUT_BUCKET=${OUT_BUCKET}}" \
    --zip-file "fileb://${ZIP_FILE}" >/dev/null
  # Warten, bis die Funktion bereit ist (Status "Active").
  aws lambda wait function-active-v2 --function-name "$LAMBDA_NAME"
fi

# -----------------------------------------------------------------------------
# 5. Erlaubnis: Der In-Bucket darf die Lambda-Funktion aufrufen.
#    Das muss VOR dem Trigger (Schritt 6) passieren. Eine alte Erlaubnis mit
#    derselben Id wird zuerst gelöscht ("|| true": kein Fehler, falls es noch
#    keine gibt), damit sie nie doppelt vorhanden ist.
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
# 6. Trigger: Wird im In-Bucket eine neue .jpg-, .jpeg- oder .png-Datei
#    abgelegt, startet S3 die Lambda-Funktion. Für jede Endung gibt es eine
#    eigene Regel (pro Regel ist nur ein Suffix-Filter möglich).
#    Der Befehl ersetzt immer die komplette Trigger-Konfiguration und kann
#    deshalb beliebig oft ausgeführt werden.
# -----------------------------------------------------------------------------
echo "==> S3-Trigger ..."
NOTIFICATION=$(cat <<EOF
{
  "LambdaFunctionConfigurations": [
    {
      "Id": "trigger-jpg",
      "LambdaFunctionArn": "${LAMBDA_ARN}",
      "Events": ["s3:ObjectCreated:*"],
      "Filter": {"Key": {"FilterRules": [{"Name": "suffix", "Value": ".jpg"}]}}
    },
    {
      "Id": "trigger-jpeg",
      "LambdaFunctionArn": "${LAMBDA_ARN}",
      "Events": ["s3:ObjectCreated:*"],
      "Filter": {"Key": {"FilterRules": [{"Name": "suffix", "Value": ".jpeg"}]}}
    },
    {
      "Id": "trigger-png",
      "LambdaFunctionArn": "${LAMBDA_ARN}",
      "Events": ["s3:ObjectCreated:*"],
      "Filter": {"Key": {"FilterRules": [{"Name": "suffix", "Value": ".png"}]}}
    }
  ]
}
EOF
)
aws s3api put-bucket-notification-configuration --bucket "$IN_BUCKET" \
  --notification-configuration "$NOTIFICATION"

# -----------------------------------------------------------------------------
# 7. Zum Schluss alle Namen ausgeben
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
