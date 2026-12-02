# M346 – FaceRecognition (Gruppe JeJoEn)

Cloud-Service im AWS Learner Lab, der bekannte Persönlichkeiten auf Fotos erkennt.
Ein Foto wird in einen S3-Bucket hochgeladen, eine Lambda-Funktion lässt es von
Amazon Rekognition auswerten und legt das Ergebnis als JSON in einem zweiten Bucket ab.

> **Status:** Skelett. Abschnitte mit *TODO* werden ergänzt, sobald die jeweilige Komponente fertig und getestet ist.

## Ausgangslage

Im Modul 346 (Cloudlösungen konzipieren und realisieren) soll ein Service mit AWS-Komponenten
vollautomatisch per Skript (Infrastructure as Code) bereitgestellt werden. Wir verwenden das
AWS Learner Lab (Region `us-east-1`, vorhandene IAM-Rolle `LabRole`) und einen Linux-Client mit AWS CLI v2.

## Architektur

```mermaid
flowchart LR
    U[Linux-Client<br/>test.sh] -- Foto hochladen --> IN[(S3 In-Bucket)]
    IN -- S3 Event Trigger --> L[Lambda<br/>Node.js]
    L -- RecognizeCelebrities --> R[Amazon Rekognition]
    L -- Ergebnis als JSON --> OUT[(S3 Out-Bucket)]
    L -- Namen + MatchConfidence --> CW[CloudWatch Logs]
    U -- JSON herunterladen --> OUT
```

**Legende:** Rechtecke mit Rundung = Speicher (S3), Rechtecke = Rechenleistung bzw. Dienste. Pfeile zeigen den Datenfluss.

| Komponente | Aufgabe |
|---|---|
| In-Bucket | Nimmt die hochgeladenen Fotos entgegen und löst den Trigger aus |
| Lambda (Node.js) | Ruft Rekognition auf, schreibt JSON in den Out-Bucket, loggt Namen |
| Amazon Rekognition | Erkennt bekannte Personen (`RecognizeCelebrities`) |
| Out-Bucket | Speichert die vollständige Antwort als JSON |
| CloudWatch Logs | Zeigt Name und MatchConfidence jeder erkannten Person |
| `scripts/init.sh` | Installiert alles automatisch (IaC) |
| `scripts/test.sh` | Lädt ein Foto hoch und zeigt das Ergebnis an |

## Voraussetzungen

- Linux-Client (z. B. Ubuntu/WSL) mit `aws` CLI v2, `zip` und `jq`
- Gestartetes AWS Learner Lab, Credentials aus «AWS Details» in `~/.aws/credentials`
  (die Credentials gehören **nie** ins Repo und laufen nach ca. 4 Stunden ab)

## Inbetriebnahme

TODO – wird nach dem ersten erfolgreichen Durchlauf von `init.sh` ergänzt. Vorgesehen:

```bash
git clone https://github.com/JesseSchule/M346_JeJoEn.git
cd M346_JeJoEn
aws sts get-caller-identity     # prüft, ob die Credentials gültig sind
./scripts/init.sh
```

Alle Namen (Buckets, Lambda, Region) lassen sich zentral in [`config.env`](config.env) ändern.

## Verwendung

TODO – wird mit `test.sh` ergänzt. Vorgesehen:

```bash
./scripts/test.sh test-images/beispiel.jpg
```

## Weitere Dokumentation

| Dokument | Inhalt |
|---|---|
| [Testprotokoll](docs/testprotokoll.md) | Testfälle mit Screenshots und Fazit |
| [Aufgabenverteilung](docs/aufgabenverteilung.md) | Wer macht was, Zeitplan, Reflexion |
| [KI-Nutzung](docs/ki-nutzung.md) | Eingesetzte KI-Tools pro Komponente |

## Quellen

- [Amazon Rekognition – Celebrity Recognition](https://docs.aws.amazon.com/rekognition/latest/dg/celebrities.html)
- [RecognizeCelebrities API](https://docs.aws.amazon.com/rekognition/latest/APIReference/API_RecognizeCelebrities.html)
- [Lambda mit S3-Trigger (Tutorial)](https://docs.aws.amazon.com/lambda/latest/dg/with-s3-example.html)
- [AWS CLI – put-bucket-notification-configuration](https://docs.aws.amazon.com/cli/latest/reference/s3api/put-bucket-notification-configuration.html)
- [AWS SDK for JavaScript v3 – Rekognition Client](https://docs.aws.amazon.com/AWSJavaScriptSDK/v3/latest/client/rekognition/)
