#!/usr/bin/env bash
# =============================================================================
# test.sh – Testet den FaceRecognition-Service
# Autor:  Enes
# Datum:  2026-12-09, überarbeitet 2026-12-16 (Vereinfachung mit KI-Unterstützung, siehe README)
# Quellen:
#   - https://docs.aws.amazon.com/cli/latest/reference/s3/cp.html
#   - https://docs.aws.amazon.com/cli/latest/reference/s3api/head-object.html
#   - https://jqlang.github.io/jq/manual/
#
# Aufruf: ./scripts/test.sh <bild.jpg>
#         (Pfad zu einem eigenen Foto; .jpg, .jpeg oder .png)
#
# Ablauf: Bild in den In-Bucket hochladen, warten bis die Lambda das Ergebnis
#         (<bildname>.json) im Out-Bucket abgelegt hat, JSON nach output/
#         herunterladen und Name + MatchConfidence der erkannten Personen
#         ausgeben. Das Skript ist beliebig oft ausführbar.
# =============================================================================

# Bei jedem Fehler sofort abbrechen (-e), nicht gesetzte Variablen als Fehler
# behandeln (-u) und Fehler in Pipes nicht verschlucken (pipefail).
set -euo pipefail

# In das Hauptverzeichnis des Repos wechseln, egal von wo das Skript startet.
cd "$(dirname "$0")/.."

# Einstellungen aus config.env laden (Region, Bucket-Namen, ...).
# shellcheck source=/dev/null
source ./config.env

export AWS_DEFAULT_REGION="$AWS_REGION"
export AWS_PAGER=""

# Fehlermeldung ausgeben und das Skript beenden.
fehler() {
  echo "FEHLER: $*" >&2
  exit 1
}

# -----------------------------------------------------------------------------
# 1. Eingaben prüfen
# -----------------------------------------------------------------------------
# Das Bild ist der 1. Parameter und muss angegeben werden.
IMAGE="${1:-}"
[ -n "$IMAGE" ] || fehler "Kein Bild angegeben. Aufruf: ./scripts/test.sh <bild.jpg>"

for tool in aws jq; do
  command -v "$tool" >/dev/null 2>&1 || fehler "'$tool' ist nicht installiert."
done

[ -f "$IMAGE" ] || fehler "Bild '$IMAGE' nicht gefunden. Aufruf: ./scripts/test.sh <bild.jpg>"

# Der Trigger reagiert nur auf .jpg, .jpeg und .png (klein geschrieben).
case "$IMAGE" in
  *.jpg | *.jpeg | *.png) ;;
  *) fehler "Nur Dateien mit der Endung .jpg, .jpeg oder .png (klein geschrieben) sind erlaubt." ;;
esac

# -----------------------------------------------------------------------------
# 2. Namen bauen (gleiche Regel wie in init.sh: <Prefix>-<Account-ID>)
# -----------------------------------------------------------------------------
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text) \
  || fehler "Kein AWS-Zugang. Credentials in ~/.aws/credentials aktuell? (Learner Lab gestartet?)"
IN_BUCKET="${IN_BUCKET_PREFIX}-${ACCOUNT_ID}"
OUT_BUCKET="${OUT_BUCKET_PREFIX}-${ACCOUNT_ID}"

FILE_NAME=$(basename "$IMAGE")          # nur der Dateiname, ohne Ordner
RESULT_KEY="${FILE_NAME}.json"          # so nennt die Lambda die Ergebnisdatei
RESULT_FILE="output/${RESULT_KEY}"      # hierhin laden wir sie herunter
mkdir -p output

# -----------------------------------------------------------------------------
# 3. Altes Ergebnis löschen (sonst würden wir bei einer Wiederholung das alte
#    finden) und das Bild hochladen. Der Upload startet die Lambda.
# -----------------------------------------------------------------------------
aws s3 rm "s3://${OUT_BUCKET}/${RESULT_KEY}" --quiet || true
rm -f "$RESULT_FILE"

echo "==> Lade '${IMAGE}' nach s3://${IN_BUCKET}/${FILE_NAME} hoch ..."
aws s3 cp "$IMAGE" "s3://${IN_BUCKET}/${FILE_NAME}" --quiet

# -----------------------------------------------------------------------------
# 4. Auf das Ergebnis warten: alle 3 Sekunden nachsehen, ob die Datei im
#    Out-Bucket liegt. Nach 30 Versuchen (= 90 Sekunden) geben wir auf.
# -----------------------------------------------------------------------------
echo "==> Warte auf Ergebnis (max. 90 s) ..."
fertig=nein
for _ in $(seq 1 30); do
  if aws s3api head-object --bucket "$OUT_BUCKET" --key "$RESULT_KEY" >/dev/null 2>&1; then
    fertig=ja
    break
  fi
  sleep 3
done

if [ "$fertig" = "nein" ]; then
  fehler "Nach 90 s kein Ergebnis. Fehlersuche: aws logs tail /aws/lambda/${LAMBDA_NAME} --since 10m"
fi

# -----------------------------------------------------------------------------
# 5. Ergebnis herunterladen und anzeigen
# -----------------------------------------------------------------------------
aws s3 cp "s3://${OUT_BUCKET}/${RESULT_KEY}" "$RESULT_FILE" --quiet
echo "==> Ergebnis gespeichert in ${RESULT_FILE}"
echo

# Hat die Lambda einen Fehler gemeldet (z. B. falsches Bildformat)?
# Dann steht im JSON ein Feld "error".
if jq -e 'has("error")' "$RESULT_FILE" >/dev/null; then
  fehler "Lambda meldet: $(jq -r '"\(.error): \(.message)"' "$RESULT_FILE")"
fi

echo "Bild: ${FILE_NAME}"

# Anzahl der erkannten Personen aus dem JSON lesen.
ANZAHL=$(jq '.CelebrityFaces | length' "$RESULT_FILE")
if [ "$ANZAHL" -eq 0 ]; then
  echo "Keine bekannte Person erkannt."
else
  echo "Erkannte Personen (${ANZAHL}):"
  # Pro Person eine Zeile "Name: Confidence %" (auf 2 Nachkommastellen gerundet).
  jq -r '.CelebrityFaces[] | "  - \(.Name): \((.MatchConfidence * 100 | round) / 100) %"' "$RESULT_FILE"
fi
echo "Unbekannte Gesichter: $(jq '.UnrecognizedFaces | length' "$RESULT_FILE")"
