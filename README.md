# M346 – FaceRecognition (Gruppe JeJoEn)

Cloud-Service im AWS Learner Lab, der bekannte Persönlichkeiten auf Fotos erkennt.
Ein Foto wird in einen S3-Bucket hochgeladen, eine Lambda-Funktion lässt es von Amazon Rekognition
auswerten und legt das Ergebnis als JSON in einem zweiten Bucket ab. Name und Trefferwahrscheinlichkeit
(MatchConfidence) erscheinen zusätzlich im Log.

**Gruppe:** Jesse, Johannes, Enes · **Modul:** 346 Cloudlösungen konzipieren und realisieren, GBS St. Gallen

## Inhaltsverzeichnis

| Kapitel | Inhalt |
|---|---|
| [Überblick](#überblick) | Ausgangslage |
| [Architektur](#architektur) | Grafik, Legende, Komponenten |
| [Anleitung](#anleitung) | Voraussetzungen, Inbetriebnahme, Konfiguration, Verwendung, Aufräumen, Fehlersuche |
| [Tests](#tests) | Übersicht und Links zu den Testprotokollen |
| [KI-Nutzung](#ki-nutzung) | Eingesetzte KI pro Komponente |
| [Projektorganisation](#projektorganisation) | Aufgabenverteilung, Zeitplan, Probleme, Reflexion |
| [Repo-Struktur](#repo-struktur) | Alle Dateien mit Link |
| [Quellen](#quellen) | Verwendete Dokumentation |

---

## Überblick

**Ausgangslage:** Im Modul 346 soll ein Cloud-Service mit AWS-Komponenten vollautomatisch per Skript
(Infrastructure as Code) bereitgestellt werden. Wir verwenden das AWS Learner Lab (Region `us-east-1`,
vorhandene IAM-Rolle `LabRole`, es dürfen keine eigenen Rollen erstellt werden) und einen Linux-Client
mit AWS CLI v2.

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

- Linux-Client (z. B. Ubuntu) mit AWS CLI v2, `zip`, `jq` und `git`. Getestet mit AWS CLI 2.43.5; ältere Versionen
  (z. B. 2.1.11 im Terminal des Learner Labs) haben wir nicht getestet
- Gestartetes AWS Learner Lab. Die Credentials aus «AWS Details → AWS CLI → Show» stehen in
  `~/.aws/credentials` (sie laufen nach ca. 4 Stunden ab und gehören **nie** ins Repo)
- Region `us-east-1` (in `~/.aws/config` oder über [`config.env`](config.env))

#### Programme installieren

Auf Ubuntu/Debian die benötigten Programme installieren (`nano` ist der Texteditor, den wir unten verwenden):

```bash
sudo apt update && sudo apt install -y git zip unzip jq nano curl
```

AWS CLI v2 installieren (offizielle Anleitung: [AWS CLI installieren](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)):

```bash
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
```

```bash
unzip awscliv2.zip && sudo ./aws/install
```

Kontrolle (die Versionsnummer wird angezeigt):

```bash
aws --version
```

#### Credentials und Region eintragen

Die AWS CLI braucht die Zugangsdaten des Learner Labs. Sie werden in der Datei `~/.aws/credentials` abgelegt:

1. Im Learner Lab auf **Start Lab** klicken und warten, bis der Punkt neben «AWS» grün ist.
2. Auf **AWS Details** klicken, bei «AWS CLI» auf **Show** klicken und den ganzen Text kopieren
   (er beginnt mit `[default]` und enthält `aws_access_key_id`, `aws_secret_access_key` und `aws_session_token`).
3. Ordner anlegen und die Datei mit `nano` öffnen:

```bash
mkdir -p ~/.aws
```

```bash
nano ~/.aws/credentials
```

4. Den kopierten Text einfügen (im Terminal meist **Strg+Shift+V**), mit **Strg+O** und **Enter** speichern und mit **Strg+X** beenden.
5. Genauso die Region eintragen: `nano ~/.aws/config` öffnen, diese zwei Zeilen einfügen, speichern und beenden:

```ini
[default]
region = us-east-1
```

Die Credentials laufen nach ca. 4 Stunden ab. Danach den Vorgang ab Schritt 2 wiederholen und den alten Text ersetzen.

Zugang prüfen (es erscheinen die Account-ID und die Rolle, kein Fehler):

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
| `LAMBDA_HANDLER` | Einstiegsfunktion im Lambda-Code (nicht ändern) | `index.handler` |
| `LAB_ROLE_NAME` | Bestehende IAM-Rolle im Learner Lab | `LabRole` |

Bucket-Namen sind weltweit eindeutig, deshalb hängen die Skripte die AWS-Account-ID an
(z. B. `facerecognition-in-123456789012`).

### Verwendung

Foto mit dem Testskript hochladen und auswerten. Als Parameter **muss** der Pfad zu einem eigenen
Foto (`.jpg`, `.jpeg` oder `.png`) angegeben werden. Das Foto sollte eine bekannte Person deutlich zeigen.
Testfotos liegen aus Urheberrechtsgründen nicht im Repo. Der Ordner `test-images/` ist in der `.gitignore`
eingetragen und kann für eigene Fotos verwendet werden:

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

### Aufräumen (optional)

Nach dem Test lässt sich alles wieder entfernen (Buckets samt Inhalt und Lambda). Die Namen stammen aus
[`config.env`](config.env), `<ACCOUNT_ID>` ist die Ausgabe von `aws sts get-caller-identity --query Account --output text`:

```bash
aws s3 rb s3://facerecognition-in-<ACCOUNT_ID> --force
```

```bash
aws s3 rb s3://facerecognition-out-<ACCOUNT_ID> --force
```

```bash
aws lambda delete-function --function-name facerecognition-lambda
```

Mit `./scripts/init.sh` lässt sich der Service jederzeit neu installieren.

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
Testperson, Zeitpunkt, Screenshot und Fazit. Die Gesamtübersicht steht im [Testprotokoll](tests/README.md).

Nach der Vereinfachung der Skripte am 16.12.2026 haben wir alle vier Testfälle wiederholt. Alle liefern dasselbe
Ergebnis. Die Screenshots stammen vom ersten Testlauf am 09.12.2026 und gelten weiterhin.

| Nr. | Testfall | Ergebnis | Protokoll |
|---|---|---|---|
| 1 | Eine bekannte Person | ✔ bestanden | [Testfall 1](tests/testfall-1.md) |
| 2 | Mehrere bekannte Personen | ✔ bestanden | [Testfall 2](tests/testfall-2.md) |
| 3 | Keine bekannte Person | ✔ bestanden | [Testfall 3](tests/testfall-3.md) |
| 4 | Ungültige Datei | ✔ bestanden | [Testfall 4](tests/testfall-4.md) |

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
| [`config.env`](config.env), `.gitignore`, `.gitattributes`, Repo-Struktur | Von Claude erstellt | Von uns reviewed und angepasst: Struktur nach unserem Projektplan; Runtime `nodejs22.x` im Learner Lab geprüft |
| [`scripts/init.sh`](scripts/init.sh) | Von Claude geschrieben, mit simulierter AWS-CLI geprüft | Code von uns reviewed und abgeändert; im Learner Lab ausgeführt, zweiter Lauf zur Prüfung der Wiederholbarkeit |
| [`scripts/test.sh`](scripts/test.sh) | Von Claude geschrieben, mit simulierter AWS-CLI geprüft | Code von uns reviewed und abgeändert; mit eigenen Fotos im Learner Lab getestet |
| [`lambda/index.mjs`](lambda/index.mjs) | Von Claude geschrieben, mit simuliertem SDK geprüft | Code von uns reviewed und abgeändert; im Learner Lab mit Rekognition getestet |
| Dieses README, [Projektorganisation](#projektorganisation) | Entwürfe von Claude | Von uns reviewed, geprüft, angepasst und ergänzt |
| [Testprotokoll](tests/README.md) und [Testfälle](tests/testfall-1.md) | Text von Claude aus unseren Screenshots formuliert | Texte von uns reviewed und angepasst; Tests selbst durchgeführt, Screenshots selbst gemacht, Ergebnisse geprüft |

Änderungen am KI-Code:

- **16.12.2026:** Auf unseren Wunsch hat Claude `init.sh`, `test.sh` und `lambda/index.mjs` vereinfacht, damit wir jede Zeile erklären können (weniger Hilfsfunktionen, einfachere Kommentare, Trigger als lesbares JSON). Das Verhalten ist gleich geblieben. Geprüft mit `shellcheck` und simulierter AWS-CLI bzw. simuliertem SDK. Danach hat Johannes die vereinfachten Skripte im Learner Lab erneut ausgeführt: `init.sh` (Aktualisierung der bestehenden Installation) lief fehlerfrei, `test.sh` lieferte für ein Foto (`CW.jpeg`) ein Ergebnis und meldete bei einer ungültigen Datei den erwarteten Fehler. Die Screenshots im [Testprotokoll](tests/README.md) stammen vom 09.12.2026. Die Testfälle wurden mit den vereinfachten Skripten wiederholt und lieferten dasselbe Ergebnis.
- **16.12.2026:** Auf unseren Wunsch hat Claude zusätzlich den Vorgabewert für das Testbild in `test.sh` entfernt (das Foto muss jetzt als Parameter angegeben werden, passend zur Anleitung), `test-images/` in die `.gitignore` aufgenommen, die Datumsangaben in den Dateikopfzeilen nachgeführt und die Reflexion formuliert.
- **16.12.2026:** Auf unseren Wunsch hat Claude die Anleitung ergänzt: Installation der Programme, Eintragen der Learner-Lab-Credentials mit `nano` und Region.

### Ohne KI (Team)

- AWS Learner Lab starten, AWS CLI und Credentials auf den eigenen Rechnern einrichten
- Testfälle auswählen und im Learner Lab durchführen, Screenshots machen
- GitHub-Verwaltung, Commits mit den eigenen Konten

Zusätzlich hat Claude bei der Fehlersuche (AWS CLI, Credentials, Git/GitHub) beraten. Die Befehle wurden von uns ausgeführt.

## Projektorganisation

Gruppe **JeJoEn**: Jesse, Johannes, Enes. **Abgabe:** Mittwoch, 23.12.2026, 23:59 Uhr (Link per Teams an die Lehrperson).
**Projektprüfung:** Mittwoch, 06.01.2027.

### Aufgabenverteilung

«Verantwortlich» heisst: Die Person testet ihren Bereich im Learner Lab, passt ihn an, committet ihn mit dem
eigenen GitHub-Account und kann ihn in der Einzelprüfung erklären. Alle drei müssen am Schluss aber **jede**
Komponente verstehen.

| Bereich | Verantwortlich | Review |
|---|---|---|
| Infrastruktur: [`scripts/init.sh`](scripts/init.sh), [`config.env`](config.env) | Johannes | Jesse |
| Lambda: [`lambda/index.mjs`](lambda/index.mjs) | Jesse | Enes |
| Test: [`scripts/test.sh`](scripts/test.sh), [`tests/`](tests/README.md) | Enes | Johannes |

| Dokumentation | Verantwortlich |
|---|---|
| Überblick, Architektur, Inbetriebnahme, Konfiguration (dieses README) | Johannes |
| Verwendung (dieses README), [Testprotokoll](tests/README.md) mit Screenshots | Enes |
| KI-Nutzung, Projektorganisation, Reflexion (dieses README) | Jesse |

### Zeitplan

| Phase | Bis | Ziel | Stand |
|---|---|---|---|
| Setup | 03.12. | Repo, Rollen, Learner Lab bei allen lauffähig | Repo-Skelett am 02.12. angelegt |
| Technischer Durchstich | 05.12. | `init.sh` legt Buckets, Lambda, Trigger an | `init.sh` am 09.12. erstmals im Learner Lab ausgeführt |
| Funktion | 10.12. | Lambda und `test.sh` funktionieren | Am 09.12. im Learner Lab getestet (bekannte Person, mehrere Personen, unbekanntes Gesicht) |
| Härten | 13.12. | Skripte mehrfach ausführbar, Namen konfigurierbar | `init.sh` und `test.sh` am 09.12. mehrfach fehlerfrei ausgeführt, Namen in `config.env` |
| Tests & Doku | 18.12. | ≥ 3 Testfälle mit Screenshots, Doku komplett | Vier Testfälle am 09.12. dokumentiert, Doku und Reflexion am 16.12. geschrieben |
| Abgabe | 23.12. | Repo-Link per Teams an die Lehrperson, danach keine Commits mehr | Link bis 23.12., 23:59 Uhr per Teams; Lehrperson `frm1971` ist als Collaborator eingeladen |

### Probleme und Lösungen

| Problem | Ursache | Lösung |
|---|---|---|
| `ExpiredToken` im Terminal des Learner Labs | Die Zugangsdaten dort waren abgelaufen; das Lab-Terminal hat ausserdem eine veraltete AWS CLI (2.1.11) und Ubuntu 16.04 | Arbeit auf einem eigenen Linux-Client mit aktueller AWS CLI (2.43.5), Credentials aus «AWS Details» in `~/.aws/credentials` |
| `test.sh`: «Bild nicht gefunden» | Beim Einfügen eines Dateipfads ins Terminal kam ein Fremdzeichen (`~`) dazu | Pfad von Hand eintippen, Bild nach `test-images/` kopieren |
| Testfotos mit unklarer Lizenz | Die Fotos stammen aus einer Bildersuche | Fotos nicht im Repo, nur Screenshots der Ergebnisse |

### Reflexion

Insgesamt ist das Projekt gut gelaufen: Der Service tut, was der Projektauftrag verlangt, und alle vier
Testfälle sind bestanden. Die Aufgabenverteilung (Infrastruktur, Lambda, Test) hat funktioniert, und die
frühen Commits haben uns geholfen, schon in der ersten Woche einen lauffähigen Durchstich zu haben.

**Was gut lief**

- Die Skripte sind mehrfach ausführbar. Dank `config.env` stehen alle Namen an einer Stelle.
- `init.sh` und `test.sh` liefen im Learner Lab fehlerfrei, auch nach der Vereinfachung am 16.12.2026.
- Die Lambda schreibt auch bei einer ungültigen Datei ein Ergebnis, deshalb wartet `test.sh` nie bis zum Timeout.

**Was schwierig war**

- Abgelaufene Credentials und das Lab-Terminal mit veralteter AWS CLI kosteten Zeit. Wir arbeiten deshalb
  auf einem eigenen Linux-Client.
- Die Skripte waren zuerst zu komplex. Wir haben sie vereinfacht, damit wir jede Zeile erklären können.

**Was wir beim nächsten Mal anders machen**

- Die Anleitung früher von jemandem testen lassen, der nicht an den Skripten gearbeitet hat, damit Lücken früher auffallen.
- Testfotos mit klarer Lizenz von Anfang an bereitstellen.
- Nach jeder Änderung an den Skripten die Testfälle gleich wiederholen und dokumentieren.

## Repo-Struktur

| Pfad | Inhalt |
|---|---|
| [`README.md`](README.md) | Diese Datei: Einstieg, Anleitung, KI-Nutzung, Projektorganisation |
| [`config.env`](config.env) | Zentrale Namen und Einstellungen |
| [`scripts/init.sh`](scripts/init.sh) | Installation (Infrastructure as Code) |
| [`scripts/test.sh`](scripts/test.sh) | Testskript |
| [`lambda/index.mjs`](lambda/index.mjs) | Lambda-Code |
| [`tests/`](tests/README.md) | Testprotokoll: Übersicht, ein Protokoll pro Testfall, Screenshots |
| `.gitignore`, `.gitattributes` | Verhindern, dass Zips, Credentials und Testoutput ins Repo kommen, und erzwingen LF-Zeilenenden für die Skripte |

## Quellen

- [Amazon Rekognition – Celebrity Recognition](https://docs.aws.amazon.com/rekognition/latest/dg/celebrities.html)
- [RecognizeCelebrities API](https://docs.aws.amazon.com/rekognition/latest/APIReference/API_RecognizeCelebrities.html)
- [Lambda mit S3-Trigger (Tutorial)](https://docs.aws.amazon.com/lambda/latest/dg/with-s3-example.html)
- [AWS CLI – put-bucket-notification-configuration](https://docs.aws.amazon.com/cli/latest/reference/s3api/put-bucket-notification-configuration.html)
- [AWS SDK for JavaScript v3 – Rekognition Client](https://docs.aws.amazon.com/AWSJavaScriptSDK/v3/latest/client/rekognition/)
- [AWS CLI installieren](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
