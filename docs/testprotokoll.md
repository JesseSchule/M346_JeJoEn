# Testprotokoll

Getestet wird der FaceRecognition-Service mit dem Testskript [`scripts/test.sh`](../scripts/test.sh).
Das Skript lädt ein Foto in den In-Bucket, wartet auf die Lambda, lädt das JSON aus dem Out-Bucket
und zeigt Name und MatchConfidence der erkannten Personen an.

## Testumgebung

| Angabe | Wert |
|---|---|
| Testperson | Johannes |
| Datum | Mittwoch, 09.12.2026 (Zeitangabe pro Testfall, MEZ) |
| Plattform | AWS Learner Lab, Region `us-east-1` |
| Linux-Client | Ubuntu 22.04, AWS CLI 2.43.5 |
| Service | installiert mit `scripts/init.sh` (Runtime `nodejs22.x`) |
| In-Bucket / Out-Bucket | `facerecognition-in-225646466995` / `facerecognition-out-225646466995` |

Die Testfotos liegen aus Urheberrechtsgründen **nicht** im Repository. Die Screenshots zeigen die
Ergebnisse.

## Übersicht

| Nr. | Testfall | Zeitpunkt | Erwartet | Resultat |
|---|---|---|---|---|
| 1 | Eine bekannte Person | 11:10:07 | Person wird erkannt | ✔ bestanden |
| 2 | Mehrere bekannte Personen | 11:10:40 | Alle Personen werden erkannt | ✔ bestanden |
| 3 | Keine bekannte Person | 11:11:32 | Leeres Ergebnis, kein Absturz | ✔ bestanden |
| 4 | Ungültige Datei | 11:12:17 | Verständliche Fehlermeldung, kein Absturz | ✔ bestanden |

## Testfall 1 – Eine bekannte Person

- **Testperson / Zeitpunkt:** Johannes, 09.12.2026, 11:10:07
- **Ausgangslage:** Service ist installiert. Testfoto `beispiel.jpg` zeigt eine bekannte Person (Porträtfoto).
- **Aufruf:** `./scripts/test.sh test-images/beispiel.jpg`
- **Erwartet:** Die Person wird mit hoher MatchConfidence erkannt, es gibt keine unbekannten Gesichter.
- **Tatsächlich:** Erkannt wird **Donald Trump** mit **100 %** MatchConfidence, unbekannte Gesichter: 0.
  Das Ergebnis liegt als `beispiel.jpg.json` im Out-Bucket.

![Testfall 1: Ausgabe von test.sh](images/test1-terminal.png)

*Abbildung 1: Terminal mit Uhrzeit und Ausgabe von `test.sh` für Testfall 1.*

- **Fazit:** Bestanden. Der gesamte Ablauf (Upload, Trigger, Rekognition, JSON, Ausgabe) funktioniert.
  Massnahmen sind nicht nötig.

## Testfall 2 – Mehrere bekannte Personen

- **Testperson / Zeitpunkt:** Johannes, 09.12.2026, 11:10:40
- **Ausgangslage:** Service ist installiert. Testfoto `mehrere-personen.jpg` zeigt mehrere bekannte Personen.
- **Aufruf:** `./scripts/test.sh test-images/mehrere-personen.jpg`
- **Erwartet:** Alle bekannten Personen werden mit Name und MatchConfidence ausgegeben.
- **Tatsächlich:** Es werden drei Personen erkannt, unbekannte Gesichter: 0.

| Name | MatchConfidence |
|---|---|
| Tom Holland | 99,99 % |
| Zendaya | 99,98 % |
| Jimmy Hansra | 83,56 % |

![Testfall 2: Ausgabe von test.sh](images/test2-terminal.png)

*Abbildung 2: Terminal mit Uhrzeit und Ausgabe von `test.sh` für Testfall 2.*

- **Fazit:** Bestanden. Mehrere Personen auf einem Foto werden erkannt und einzeln ausgegeben.
  Die dritte Erkennung hat mit 83,56 % eine deutlich tiefere MatchConfidence als die beiden anderen.
  **Empfehlung:** Treffer mit tieferen Werten (z. B. unter 90 %) sollten von Hand geprüft werden.

## Testfall 3 – Keine bekannte Person

- **Testperson / Zeitpunkt:** Johannes, 09.12.2026, 11:11:32
- **Ausgangslage:** Service ist installiert. Testfoto `zweite-person.jpg` zeigt eine Person, die Rekognition nicht als bekannte Persönlichkeit erkennt.
- **Aufruf:** `./scripts/test.sh test-images/zweite-person.jpg`
- **Erwartet:** Leeres Ergebnis ohne Absturz, `test.sh` meldet, dass keine bekannte Person erkannt wurde.
- **Tatsächlich:** `test.sh` gibt «Keine bekannte Person erkannt.» aus, unbekannte Gesichter: 1.
  In der JSON-Datei ist `CelebrityFaces` leer, das Gesicht steht unter `UnrecognizedFaces`.

![Testfall 3: Ausgabe von test.sh](images/test3-terminal.png)

*Abbildung 3: Terminal mit Uhrzeit und Ausgabe von `test.sh` für Testfall 3.*

- **Fazit:** Bestanden. Das Fehlen eines Treffers führt zu keinem Fehler, das Gesicht wird als unbekannt gezählt.
  Massnahmen sind nicht nötig.

## Testfall 4 – Ungültige Datei

- **Testperson / Zeitpunkt:** Johannes, 09.12.2026, 11:12:17
- **Ausgangslage:** Service ist installiert. Die Datei `/tmp/kaputt.jpg` enthält nur den Text «kein bild», ist also kein gültiges Bild, hat aber die Endung `.jpg`.
- **Aufruf:** `./scripts/test.sh /tmp/kaputt.jpg`
- **Erwartet:** Die Lambda meldet den Fehler, `test.sh` zeigt eine verständliche Fehlermeldung und wartet nicht bis zum Timeout.
- **Tatsächlich:** `test.sh` gibt aus: `FEHLER: Lambda meldet: InvalidImageFormatException: Request has invalid image format`.
  Das Skript bricht danach ab. Das Ergebnis ist schon vor dem Timeout eingetroffen.

![Testfall 4: Ausgabe von test.sh](images/test4-terminal.png)

*Abbildung 4: Terminal mit Uhrzeit und Fehlermeldung von `test.sh` für Testfall 4.*

- **Fazit:** Bestanden. Die Fehlerbehandlung der Lambda funktioniert: Der Fehler landet als JSON im Out-Bucket,
  `test.sh` zeigt ihn an. Massnahmen sind nicht nötig.

## Gesamtfazit

Alle vier Testfälle sind wie erwartet verlaufen. Zusätzlich wurde `init.sh` am 09.12.2026 zweimal ausgeführt
(zweiter Lauf: «Funktion existiert – aktualisiere Code und Konfiguration», ohne Fehler) und `test.sh`
mehrfach hintereinander mit verschiedenen Bildern verwendet.
