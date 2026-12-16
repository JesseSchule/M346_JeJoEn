[← README](../README.md)

# Testprotokoll

Getestet wird der FaceRecognition-Service mit dem Testskript [`scripts/test.sh`](../scripts/test.sh).
Das Skript lädt ein Foto in den In-Bucket, wartet auf die Lambda, lädt das JSON aus dem Out-Bucket
und zeigt Name und MatchConfidence der erkannten Personen an. Jeder Testfall hat ein eigenes Protokoll.

## Testumgebung

| Angabe | Wert |
|---|---|
| Testperson | Johannes |
| Datum | Mittwoch, 09.12.2026 (Zeitangabe pro Testfall, MEZ) |
| Plattform | AWS Learner Lab, Region `us-east-1` |
| Linux-Client | Ubuntu 22.04, AWS CLI 2.43.5 |
| Service | installiert mit [`scripts/init.sh`](../scripts/init.sh) (Runtime `nodejs22.x`) |
| In-Bucket / Out-Bucket | `facerecognition-in-225646466995` / `facerecognition-out-225646466995` |

Die Testfotos liegen aus Urheberrechtsgründen **nicht** im Repository. Die Screenshots zeigen die Ergebnisse.

## Übersicht

| Nr. | Testfall | Zeitpunkt | Erwartet | Resultat | Protokoll |
|---|---|---|---|---|---|
| 1 | Eine bekannte Person | 11:10:07 | Person wird erkannt | ✔ bestanden | [Testfall 1](testfall-1.md) |
| 2 | Mehrere bekannte Personen | 11:10:40 | Alle Personen werden erkannt | ✔ bestanden | [Testfall 2](testfall-2.md) |
| 3 | Keine bekannte Person | 11:11:32 | Leeres Ergebnis, kein Absturz | ✔ bestanden | [Testfall 3](testfall-3.md) |
| 4 | Ungültige Datei | 11:12:17 | Verständliche Fehlermeldung, kein Absturz | ✔ bestanden | [Testfall 4](testfall-4.md) |

## Gesamtfazit

Alle vier Testfälle sind wie erwartet verlaufen. Zusätzlich wurde `init.sh` am 09.12.2026 zweimal ausgeführt
(zweiter Lauf: «Funktion existiert – aktualisiere Code und Konfiguration», ohne Fehler) und `test.sh`
mehrfach hintereinander mit verschiedenen Bildern verwendet.
Nach der Vereinfachung der Skripte am 16.12.2026 wurden alle vier Testfälle wiederholt und lieferten dasselbe Ergebnis.
Die Screenshots stammen vom ersten Testlauf am 09.12.2026.

**Empfehlungen aus den Tests:** Treffer mit tiefer MatchConfidence (z. B. unter 90 %) von Hand prüfen (Testfall 2). Für Vorführungen frontale Fotos in guter Auflösung verwenden (Testfälle 1 und 3). Eine Dateiprüfung vor dem Upload ist möglich, aber nicht nötig (Testfall 4).

---

[← README](../README.md) · [Testfall 1 →](testfall-1.md)
