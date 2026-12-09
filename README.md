# M346 – FaceRecognition (Gruppe JeJoEn)

Cloud-Service im AWS Learner Lab, der bekannte Persönlichkeiten auf Fotos erkennt.
Ein Foto wird in einen S3-Bucket hochgeladen, eine Lambda-Funktion lässt es von
Amazon Rekognition auswerten und legt das Ergebnis als JSON in einem zweiten Bucket ab.
Namen und Trefferwahrscheinlichkeit (MatchConfidence) erscheinen zusätzlich im Log.

**Gruppe:** Jesse, Johannes, Enes · **Modul:** 346 Cloudlösungen konzipieren und realisieren, GBS St. Gallen

## Ausgangslage

Im Modul 346 soll ein Service mit AWS-Komponenten vollautomatisch per Skript bereitgestellt
werden (Infrastructure as Code). Wir verwenden das AWS Learner Lab (Region `us-east-1`,
vorhandene IAM-Rolle `LabRole`, es dürfen keine eigenen Rollen erstellt werden) und einen
Linux-Client mit AWS CLI v2. Gefordert sind zwei S3-Buckets, eine Node.js-Lambda-Funktion
mit S3-Trigger, der Einsatz von Amazon Rekognition sowie ein Installations- und ein Testskript.

## Architektur

```mermaid
flowchart LR
    U[Linux-Client<br/>test.sh] -- 1 Foto hochladen --> IN[(S3 In-Bucket)]
    IN -- 2 S3 Event Trigger --> L[Lambda<br/>Node.js]
    L -- 3 RecognizeCelebrities --> R[Amazon Rekognition]
    L -- 4 Ergebnis als JSON --> OUT[(S3 Out-Bucket)]
    L -- 4 Namen + MatchConfidence --> CW[CloudWatch Logs]
    U -- 5 JSON herunterladen --> OUT
```

**Legende:** Abgerundete Kästchen mit Zylinder = Speicher (S3), Rechtecke = Rechenleistung bzw. Dienste.
Die Pfeile zeigen den Datenfluss, die Zahlen die Reihenfolge.

| Komponente | Aufgabe |
|---|---|
| In-Bucket | Nimmt die hochgeladenen Fotos entgegen und löst den Trigger aus |
| Lambda (Node.js) | Ruft Rekognition auf, schreibt JSON in den Out-Bucket, loggt Namen |
| Amazon Rekognition | Erkennt bekannte Personen (`RecognizeCelebrities`) |
| Out-Bucket | Speichert die vollständige Antwort als JSON |
| CloudWatch Logs | Zeigt Name und MatchConfidence jeder erkannten Person |
| `scripts/init.sh` | Installiert alles automatisch (IaC), mehrfach ausführbar |
| `scripts/test.sh` | Lädt ein Foto hoch und zeigt das Ergebnis an |

## Voraussetzungen

- Linux-Client (z. B. Ubuntu) mit `aws` CLI v2, `zip`, `jq` und `git`
- Gestartetes AWS Learner Lab; die Credentials aus «AWS Details → AWS CLI → Show» stehen in
  `~/.aws/credentials` (sie laufen nach ca. 4 Stunden ab und gehören **nie** ins Repo)

Prüfen, ob der Zugang funktioniert:

```bash
aws sts get-caller-identity
```

## Inbetriebnahme

```bash
git clone https://github.com/JesseSchule/M346_JeJoEn.git
```

```bash
cd M346_JeJoEn
```

```bash
./scripts/init.sh
```

`init.sh` erstellt In-Bucket, Out-Bucket, Lambda-Funktion, Berechtigung und S3-Trigger.
Am Ende gibt es die Namen aller Komponenten aus. Das Skript kann beliebig oft ausgeführt werden:
Bestehendes wird erkannt, die Lambda wird dann nur aktualisiert.

### Konfiguration

Alle Namen lassen sich an **einer** Stelle ändern: [`config.env`](config.env).

| Variable | Bedeutung | Standardwert |
|---|---|---|
| `AWS_REGION` | Region | `us-east-1` |
| `IN_BUCKET_PREFIX` | Name des In-Buckets (Account-ID wird angehängt) | `facerecognition-in` |
| `OUT_BUCKET_PREFIX` | Name des Out-Buckets (Account-ID wird angehängt) | `facerecognition-out` |
| `LAMBDA_NAME` | Name der Lambda-Funktion | `facerecognition-lambda` |
| `LAMBDA_RUNTIME` | Node.js-Runtime | `nodejs22.x` |
| `LAB_ROLE_NAME` | Bestehende IAM-Rolle im Learner Lab | `LabRole` |

Bucket-Namen sind weltweit eindeutig, deshalb hängen die Skripte die AWS-Account-ID an
(z. B. `facerecognition-in-123456789012`).

## Verwendung

Foto mit dem Testskript hochladen und auswerten:

```bash
./scripts/test.sh test-images/beispiel.jpg
```

Das Skript lädt das Bild in den In-Bucket, wartet bis die Lambda das Ergebnis im Out-Bucket
abgelegt hat, lädt es nach `output/` herunter und zeigt Name und MatchConfidence an:

```text
Bild: beispiel.jpg
Erkannte Personen (1):
  - Jeff Bezos: 99.99 %
Unbekannte Gesichter: 0
```

Ohne Parameter wird `test-images/beispiel.jpg` verwendet.

**Ergebnisdatei:** Zu `foto.jpg` legt die Lambda `foto.jpg.json` im Out-Bucket ab. Der Inhalt ist die
vollständige Antwort von Rekognition (`CelebrityFaces`, `UnrecognizedFaces`). Bei einem Fehler enthält
die Datei stattdessen die Felder `error` und `message`.

**Log in CloudWatch:** Namen und MatchConfidence stehen auch im Log der Lambda:

```bash
aws logs tail /aws/lambda/facerecognition-lambda --since 10m
```

### Einschränkungen

- Erlaubt sind Dateien mit der Endung `.jpg`, `.jpeg` oder `.png` (**klein** geschrieben). Andere Dateien lösen die Lambda nicht aus.
- Rekognition liest Bilder bis 15 MB und nur im Format JPEG oder PNG.
- Es werden nur bekannte Persönlichkeiten erkannt. Unbekannte Gesichter erscheinen als `UnrecognizedFaces`.

### Fehlersuche

| Problem | Ursache / Lösung |
|---|---|
| `ExpiredToken` oder «Kein AWS-Zugang» | Credentials abgelaufen: neu aus «AWS Details» in `~/.aws/credentials` kopieren |
| `test.sh`: «kein Ergebnis» nach 90 s | Log der Lambda ansehen (Befehl oben) |
| `init.sh`: Bucket existiert schon | Ein anderer Account hat den Namen; `IN_BUCKET_PREFIX` in `config.env` ändern |

## Weitere Dokumentation

| Dokument | Inhalt |
|---|---|
| [Testprotokoll](docs/testprotokoll.md) | Testfälle mit Screenshots und Fazit |
| [Aufgabenverteilung](docs/aufgabenverteilung.md) | Wer macht was, Zeitplan, Reflexion |
| [KI-Nutzung](docs/ki-nutzung.md) | Eingesetzte KI-Tools pro Komponente |

## Repo-Struktur

| Pfad | Inhalt |
|---|---|
| `config.env` | Zentrale Namen und Einstellungen |
| `scripts/init.sh` | Installation (IaC) |
| `scripts/test.sh` | Testskript |
| `lambda/index.mjs` | Lambda-Code |
| `test-images/` | Beispielfotos für die Tests |
| `docs/` | Testprotokoll, Aufgabenverteilung, KI-Nutzung |

## Quellen

- [Amazon Rekognition – Celebrity Recognition](https://docs.aws.amazon.com/rekognition/latest/dg/celebrities.html)
- [RecognizeCelebrities API](https://docs.aws.amazon.com/rekognition/latest/APIReference/API_RecognizeCelebrities.html)
- [Lambda mit S3-Trigger (Tutorial)](https://docs.aws.amazon.com/lambda/latest/dg/with-s3-example.html)
- [AWS CLI – put-bucket-notification-configuration](https://docs.aws.amazon.com/cli/latest/reference/s3api/put-bucket-notification-configuration.html)
- [AWS SDK for JavaScript v3 – Rekognition Client](https://docs.aws.amazon.com/AWSJavaScriptSDK/v3/latest/client/rekognition/)
- [AWS CLI installieren](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
