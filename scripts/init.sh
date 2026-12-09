#!/usr/bin/env bash
# =============================================================================
# init.sh – Installation des FaceRecognition-Services (Infrastructure as Code)
# Autor:  Jesse
# Datum:  2026-12-09
# Quellen:
#   - https://docs.aws.amazon.com/lambda/latest/dg/with-s3-example.html
#   - https://docs.aws.amazon.com/cli/latest/reference/s3api/put-bucket-notification-configuration.html
#
# Ziel: legt In-Bucket, Out-Bucket, Lambda und S3-Trigger an. Mehrfach ausführbar.
# Status: SKELETT – die einzelnen Schritte sind noch zu implementieren.
# =============================================================================
set -euo pipefail

# In das Repo-Hauptverzeichnis wechseln, egal von wo das Skript gestartet wird
cd "$(dirname "$0")/.."
# shellcheck source=../config.env
source ./config.env

# TODO 1: Account-ID ermitteln (aws sts get-caller-identity --query Account --output text)
# TODO 2: Namen berechnen: IN_BUCKET, OUT_BUCKET, LAB_ROLE_ARN
# TODO 3: Buckets erstellen (nur wenn sie noch nicht existieren)
# TODO 4: lambda/index.mjs zippen; Lambda erstellen bzw. mit update-function-code aktualisieren
#         (Out-Bucket-Name als Umgebungsvariable mitgeben, auf "active" warten: aws lambda wait ...)
# TODO 5: aws lambda add-permission (S3 darf Lambda aufrufen) – nicht doppelt anlegen
# TODO 6: S3-Trigger auf dem In-Bucket setzen (s3:ObjectCreated:*, Filter .jpg/.jpeg/.png)
# TODO 7: Namen aller Komponenten ausgeben

echo "init.sh ist noch ein Skelett." >&2
exit 1
