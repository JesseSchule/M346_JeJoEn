#!/usr/bin/env bash
# =============================================================================
# test.sh – Testet den FaceRecognition-Service
# Autor:  Enes
# Datum:  2026-12-09
# Quellen:
#   - https://docs.aws.amazon.com/cli/latest/reference/s3/cp.html
#   - https://jqlang.github.io/jq/manual/
#
# Aufruf: scripts/test.sh [bild.jpg]
# Ziel:   Bild hochladen, auf JSON im Out-Bucket warten, JSON laden und
#         Namen + MatchConfidence ausgeben. Mehrfach ausführbar.
# Status: SKELETT – die einzelnen Schritte sind noch zu implementieren.
# =============================================================================
set -euo pipefail

cd "$(dirname "$0")/.."
# shellcheck source=../config.env
source ./config.env

IMAGE="${1:-test-images/beispiel.jpg}"   # Default: Beispielbild

# TODO 1: Bucket-Namen wie in init.sh berechnen (<PREFIX>-<Account-ID>)
# TODO 2: Prüfen, dass das Bild existiert und .jpg/.jpeg/.png ist
# TODO 3: Bild in den In-Bucket hochladen (aws s3 cp)
# TODO 4: Warten, bis <bildname>.json im Out-Bucket liegt (Polling mit Timeout)
# TODO 5: JSON nach output/ herunterladen
# TODO 6: Mit jq Namen + MatchConfidence übersichtlich ausgeben

echo "test.sh ist noch ein Skelett." >&2
exit 1
