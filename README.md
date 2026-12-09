# M346 – FaceRecognition (Gruppe JeJoEn)

Cloud-Service im AWS Learner Lab, der bekannte Persönlichkeiten auf Fotos erkennt.
Ein Foto wird in einen S3-Bucket hochgeladen, eine Lambda-Funktion lässt es von Amazon Rekognition
auswerten und legt das Ergebnis als JSON in einem zweiten Bucket ab. Name und Trefferwahrscheinlichkeit
(MatchConfidence) erscheinen zusätzlich im Log.

**Gruppe:** Jesse, Johannes, Enes · **Modul:** 346 Cloudlösungen konzipieren und realisieren, GBS St. Gallen

## Inhaltsverzeichnis

| Kapitel | Inhalt |
|---|---|
| [Überblick](#überblick) | Ausgangslage und Projektziele |
| [Architektur](#architektur) | Grafik, Legende, Komponenten |
| [Anleitung](#anleitung) | Voraussetzungen, Inbetriebnahme, Konfiguration, Verwendung, Fehlersuche |
| [Tests](#tests) | Übersicht und Links zu den Testprotokollen |
| [KI-Nutzung](#ki-nutzung) | Eingesetzte KI pro Komponente |
| [Projektorganisation](#projektorganisation) | Aufgabenverteilung und Zeitplan |
| [Repo-Struktur](#repo-struktur) | Alle Dateien mit Link |
| [Quellen](#quellen) | Verwendete Dokumentation |

---

## Überblick

**Ausgangslage:** Im Modul 346 soll ein Cloud-Service mit AWS-Komponenten vollautomatisch per Skript
(Infrastructure as Code) bereitgestellt werden. Wir verwenden das AWS Learner Lab (Region `us-east-1`,
vorhandene IAM-Rolle `LabRole`, es dürfen keine eigenen Rollen erstellt werden) und einen Linux-Client
mit AWS CLI v2.

**Projektziele:**

- Zwei S3-Buckets: ein In-Bucket für Fotos und ein Out-Bucket für Ergebnisse
- Eine Lambda-Funktion in JavaScript (Node.js), die beim Upload ins In-Bucket durch einen Trigger startet
- Erkennung bekannter Persönlichkeiten mit Amazon Rekognition (`RecognizeCelebrities`)
- Vollständiges Ergebnis als JSON im Out-Bucket, Name und MatchConfidence auf der Konsole bzw. im Log
- Ein Installationsskript ([`scripts/init.sh`](scripts/init.sh)) und ein Testskript ([`scripts/test.sh`](scripts/test.sh))
- Dokumentation in Markdown mit Testprotokollen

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

| Komponente | Aufgabe | Datei |
|---|---|---|
| In-Bucket | Nimmt die hochgeladenen Fotos entgegen und löst den Trigger aus | angelegt von [`init.sh`](scripts/init.sh) |
| Lambda (Node.js) | Ruft Rekognition auf, schreibt JSON in den Out-Bucket, loggt Namen | [`lambda/index.mjs`](lambda/index.mjs) |
| Amazon Rekognition | Erkennt bekannte Personen (`RecognizeCelebrities`) | AWS-Dienst |
| Out-Bucket | Speichert die vollständige Antwort als JSON | angelegt von [`init.sh`](scripts/init.sh) |
| CloudWatch Logs | Zeigt Name und MatchConfidence jeder erkannten Person | AWS-Dienst |
| Installationsskript | Installiert alles automatisch, mehrfach ausführbar | [`scripts/init.sh`](scripts/init.sh) |
| Testskript | Lädt ein Foto hoch und zeigt das Ergebnis an | [`scripts/test.sh`](scripts/test.sh) |
| Konfiguration | Alle Namen an einer Stelle | [`config.env`](config.env) |

## Anleitung

### Voraussetzungen

- Linux-Client (z. B. Ubuntu) mit AWS CLI v2, `zip`, `jq` und `git`
- Gestartetes AWS Learner Lab. Die Credentials aus «AWS Details → AWS CLI → Show» stehen in
  `~/.aws/credentials` (sie laufen nach ca. 4 Stunden ab und gehören **nie** ins Repo)
- Region `us-east-1` (in `~/.aws/config` oder über [`config.env`](config.env))

Zugang prüfen:

```bash
aws sts get-caller-identity
```

### Inbetriebnahme

```bash
git clone https://github.com/JesseSchule/M346_JeJoEn.git
```

```bash
cd M346_JeJoEn
```

```bash
./scripts/init.sh
```

[`init.sh`](scripts/init.sh) erstellt In-Bucket, Out-Bucket, Lambda-Funktion, Berechtigung und S3-Trigger.
Am Ende gibt es die Namen aller Komponenten aus. Das Skript kann beliebig oft ausgeführt werden:
Bestehendes wird erkannt, die Lambda wird dann nur aktualisiert.

| Schritt im Skript | Aktion |
|---|---|
| 1 | Account-ID ermitteln, daraus Bucket-Namen und Rollen-ARN ableiten |
| 2 | Beide Buckets anlegen, falls es sie noch nicht gibt |
| 3 | [`lambda/index.mjs`](lambda/index.mjs) in einem Temp-Ordner zippen |
| 4 | Lambda mit `LabRole` erstellen oder aktualisieren und auf den Status «aktiv» warten |
| 5 | Berechtigung «S3 darf die Lambda aufrufen» setzen |
| 6 | S3-Trigger für `.jpg`, `.jpeg` und `.png` setzen |
| 7 | Namen aller Komponenten ausgeben |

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

### Verwendung

Foto mit dem Testskript hochladen und auswerten. Als Parameter wird der Pfad zu einem eigenen
Foto (`.jpg`, `.jpeg` oder `.png`) angegeben:

```bash
./scripts/test.sh pfad/zum/foto.jpg
```

Das Skript lädt das Bild in den In-Bucket, wartet bis die Lambda das Ergebnis im Out-Bucket abgelegt hat,
lädt es nach `output/` herunter und zeigt Name und MatchConfidence an:

```text
Bild: foto.jpg
Erkannte Personen (1):
  - Donald Trump: 100 %
Unbekannte Gesichter: 0
```

**Ergebnisdatei:** Zu `foto.jpg` legt die Lambda `foto.jpg.json` im Out-Bucket ab. Der Inhalt ist die
vollständige Antwort von Rekognition (`CelebrityFaces`, `UnrecognizedFaces`). Bei einem Fehler enthält die
Datei stattdessen die Felder `error` und `message`.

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
| `test.sh`: Lambda meldet `InvalidImageFormatException` | Datei ist kein gültiges JPEG oder PNG |
| `init.sh`: Bucket existiert schon | Ein anderer Account nutzt den Namen: `IN_BUCKET_PREFIX` in [`config.env`](config.env) ändern |

## Tests

Der Service wurde am 09.12.2026 mit vier Testfällen geprüft. Jeder Testfall hat ein eigenes Protokoll mit
Testperson, Zeitpunkt, Screenshot und Fazit. Die Gesamtübersicht steht im [Testprotokoll](docs/testprotokoll.md).

| Nr. | Testfall | Ergebnis | Protokoll |
|---|---|---|---|
| 1 | Eine bekannte Person | ✔ bestanden | [Testfall 1](docs/tests/testfall-1.md) |
| 2 | Mehrere bekannte Personen | ✔ bestanden | [Testfall 2](docs/tests/testfall-2.md) |
| 3 | Keine bekannte Person | ✔ bestanden | [Testfall 3](docs/tests/testfall-3.md) |
| 4 | Ungültige Datei | ✔ bestanden | [Testfall 4](docs/tests/testfall-4.md) |

## KI-Nutzung

Eingesetztes Tool: **Claude Code (Anthropic)** als Programmierassistent im Chat.

### Rollen von KI und Team

| Wer | Aufgaben |
|---|---|
| **KI (Claude Code)** | Code-Entwürfe für `init.sh`, `test.sh` und die Lambda, Entwürfe für die Dokumentation, Beratung bei der Fehlersuche |
| **Team** | Projektplan, Einrichtung und Betrieb im Learner Lab, Durchführung und Bewertung der Tests, Git-Verwaltung, Verantwortung für das Ergebnis |

### KI-Nutzung pro Komponente

| Komponente | Umfang der KI | Eigener Beitrag des Teams |
|---|---|---|
| [`config.env`](config.env), `.gitignore`, `.gitattributes`, Repo-Struktur | Von Claude erstellt | Struktur nach unserem Projektplan; Runtime `nodejs22.x` im Learner Lab geprüft |
| [`scripts/init.sh`](scripts/init.sh) | Von Claude geschrieben, mit simulierter AWS-CLI geprüft | Im Learner Lab ausgeführt, zweiter Lauf zur Prüfung der Wiederholbarkeit |
| [`scripts/test.sh`](scripts/test.sh) | Von Claude geschrieben, mit simulierter AWS-CLI geprüft | Mit eigenen Fotos im Learner Lab getestet |
| [`lambda/index.mjs`](lambda/index.mjs) | Von Claude geschrieben, mit simuliertem SDK geprüft | Im Learner Lab mit Rekognition getestet |
| Dieses README, [Projektorganisation](docs/aufgabenverteilung.md) | Entwürfe von Claude | Inhalte werden vom Team geprüft und ergänzt |
| [Testprotokoll](docs/testprotokoll.md) und [Testfälle](docs/tests/testfall-1.md) | Text von Claude aus unseren Screenshots formuliert | Tests selbst durchgeführt, Screenshots selbst gemacht, Ergebnisse geprüft |

Bis zum Stand vom 09.12.2026 haben wir am KI-Code noch nichts geändert. Spätere Anpassungen tragen wir hier nach.

### Ohne KI (Team)

- AWS Learner Lab starten, AWS CLI und Credentials auf den eigenen Rechnern einrichten
- Testfälle auswählen und im Learner Lab durchführen, Screenshots machen
- GitHub-Verwaltung, Commits mit den eigenen Konten

Zusätzlich hat Claude bei der Fehlersuche (AWS CLI, Credentials, Git/GitHub) beraten. Die Befehle wurden von uns ausgeführt.

## Projektorganisation

Wer welchen Bereich verantwortet, der Zeitplan und die Reflexion stehen in der
[Aufgabenverteilung](docs/aufgabenverteilung.md).

| Bereich | Verantwortlich |
|---|---|
| Infrastruktur ([`init.sh`](scripts/init.sh), [`config.env`](config.env)) | Johannes |
| Lambda ([`index.mjs`](lambda/index.mjs)) | Jesse |
| Test ([`test.sh`](scripts/test.sh), [Testprotokoll](docs/testprotokoll.md)) | Enes |

## Repo-Struktur

| Pfad | Inhalt |
|---|---|
| [`README.md`](README.md) | Diese Datei: Einstieg, Anleitung, KI-Nutzung |
| [`config.env`](config.env) | Zentrale Namen und Einstellungen |
| [`scripts/init.sh`](scripts/init.sh) | Installation (Infrastructure as Code) |
| [`scripts/test.sh`](scripts/test.sh) | Testskript |
| [`lambda/index.mjs`](lambda/index.mjs) | Lambda-Code |
| [`docs/testprotokoll.md`](docs/testprotokoll.md) | Übersicht der Tests, Links zu den Einzelprotokollen |
| [`docs/tests/`](docs/tests/testfall-1.md) | Ein Protokoll pro Testfall |
| [`docs/aufgabenverteilung.md`](docs/aufgabenverteilung.md) | Aufgabenverteilung, Zeitplan, Reflexion |
| `docs/images/` | Screenshots der Tests |

## Quellen

- [Amazon Rekognition – Celebrity Recognition](https://docs.aws.amazon.com/rekognition/latest/dg/celebrities.html)
- [RecognizeCelebrities API](https://docs.aws.amazon.com/rekognition/latest/APIReference/API_RecognizeCelebrities.html)
- [Lambda mit S3-Trigger (Tutorial)](https://docs.aws.amazon.com/lambda/latest/dg/with-s3-example.html)
- [AWS CLI – put-bucket-notification-configuration](https://docs.aws.amazon.com/cli/latest/reference/s3api/put-bucket-notification-configuration.html)
- [AWS SDK for JavaScript v3 – Rekognition Client](https://docs.aws.amazon.com/AWSJavaScriptSDK/v3/latest/client/rekognition/)
- [AWS CLI installieren](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
