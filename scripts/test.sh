#!/usr/bin/env bash
# =============================================================================
# test.sh – Testet den FaceRecognition-Service
# Autor:  Enes
# Datum:  2026-12-09
# Quellen:
#   - https://docs.aws.amazon.com/cli/latest/reference/s3/cp.html
#   - https://docs.aws.amazon.com/cli/latest/reference/s3api/head-object.html
#   - https://jqlang.github.io/jq/manual/
#
# Aufruf: ./scripts/test.sh [bild.jpg]
#         (ohne Parameter wird test-images/beispiel.jpg verwendet)
#
# Ablauf: Bild in den In-Bucket hochladen, warten bis die Lambda das Ergebnis
#         (<bildname>.json) im Out-Bucket abgelegt hat, JSON nach output/
#         herunterladen und Name + MatchConfidence der erkannten Personen
#         ausgeben. Das Skript ist beliebig oft ausführbar.
# =============================================================================
set -euo pipefail

# In das Repo-Hauptverzeichnis wechseln, egal von wo das Skript gestartet wird
cd "$(dirname "$0")/.."

# Zentrale Konfiguration einlesen (Region, Bucket-Prefixe, ...)
# shellcheck source=/dev/null
source ./config.env

export AWS_DEFAULT_REGION="$AWS_REGION"
export AWS_PAGER=""

# Maximale Wartezeit auf das Ergebnis (Sekunden) und Abstand der Abfragen
TIMEOUT=${TIMEOUT:-90}
INTERVALL=${INTERVALL:-3}

fehler() {
  echo "FEHLER: $*" >&2
  exit 1
}

# -----------------------------------------------------------------------------
# 1. Eingaben und Voraussetzungen prüfen
# -----------------------------------------------------------------------------
IMAGE="${1:-test-images/beispiel.jpg}"

for tool in aws jq; do
  command -v "$tool" >/dev/null 2>&1 || fehler "'$tool' ist nicht installiert."
done

[ -f "$IMAGE" ] || fehler "Bild '$IMAGE' nicht gefunden. Aufruf: ./scripts/test.sh <bild.jpg>"

# Der Trigger reagiert nur auf .jpg, .jpeg und .png (klein geschrieben)
case "$IMAGE" in
  *.jpg | *.jpeg | *.png) ;;
  *) fehler "Nur Dateien mit der Endung .jpg, .jpeg oder .png (klein geschrieben) sind erlaubt." ;;
esac

# -----------------------------------------------------------------------------
# 2. Namen berechnen (gleiche Regel wie in init.sh: <Prefix>-<Account-ID>)
# -----------------------------------------------------------------------------
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)" \
  || fehler "Kein AWS-Zugang. Credentials in ~/.aws/credentials aktuell? (Learner Lab gestartet?)"
IN_BUCKET="${IN_BUCKET_PREFIX}-${ACCOUNT_ID}"
OUT_BUCKET="${OUT_BUCKET_PREFIX}-${ACCOUNT_ID}"

FILE_NAME="$(basename "$IMAGE")"
RESULT_KEY="${FILE_NAME}.json"          # so benennt die Lambda die Ergebnisdatei
RESULT_FILE="output/${RESULT_KEY}"
mkdir -p output

# -----------------------------------------------------------------------------
# 3. Altes Ergebnis löschen (sonst würden wir bei Wiederholung das alte finden)
#    und Bild hochladen. Der Upload löst die Lambda aus.
# -----------------------------------------------------------------------------
aws s3 rm "s3://${OUT_BUCKET}/${RESULT_KEY}" --quiet || true
rm -f "$RESULT_FILE"

echo "==> Lade '${IMAGE}' nach s3://${IN_BUCKET}/${FILE_NAME} hoch ..."
aws s3 cp "$IMAGE" "s3://${IN_BUCKET}/${FILE_NAME}" --quiet

# -----------------------------------------------------------------------------
# 4. Warten, bis das Ergebnis im Out-Bucket liegt (Polling mit Timeout)
# -----------------------------------------------------------------------------
echo "==> Warte auf Ergebnis (max. ${TIMEOUT} s) ..."
gewartet=0
until aws s3api head-object --bucket "$OUT_BUCKET" --key "$RESULT_KEY" >/dev/null 2>&1; do
  if [ "$gewartet" -ge "$TIMEOUT" ]; then
    fehler "Nach ${TIMEOUT} s kein Ergebnis. Fehlersuche: aws logs tail /aws/lambda/${LAMBDA_NAME} --since 10m"
  fi
  sleep "$INTERVALL"
  gewartet=$((gewartet + INTERVALL))
done

# -----------------------------------------------------------------------------
# 5. Ergebnis herunterladen und anzeigen
# -----------------------------------------------------------------------------
aws s3 cp "s3://${OUT_BUCKET}/${RESULT_KEY}" "$RESULT_FILE" --quiet
echo "==> Ergebnis gespeichert in ${RESULT_FILE}"
echo

# Hat die Lambda einen Fehler gemeldet (z. B. falsches Bildformat)?
if jq -e 'has("error")' "$RESULT_FILE" >/dev/null; then
  fehler "Lambda meldet: $(jq -r '"\(.error): \(.message)"' "$RESULT_FILE")"
fi

echo "Bild: ${FILE_NAME}"
ANZAHL="$(jq '.CelebrityFaces | length' "$RESULT_FILE")"
if [ "$ANZAHL" -eq 0 ]; then
  echo "Keine bekannte Person erkannt."
else
  echo "Erkannte Personen (${ANZAHL}):"
  # MatchConfidence auf zwei Nachkommastellen runden
  jq -r '.CelebrityFaces[] | "  - \(.Name): \((.MatchConfidence * 100 | round) / 100) %"' "$RESULT_FILE"
fi
echo "Unbekannte Gesichter: $(jq '.UnrecognizedFaces | length' "$RESULT_FILE")"
