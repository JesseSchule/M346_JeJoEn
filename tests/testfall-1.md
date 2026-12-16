[← README](../README.md) · [Testprotokoll](README.md)

# Testfall 1 – Eine bekannte Person

| Angabe | Wert |
|---|---|
| Testperson | Johannes |
| Zeitpunkt | Mittwoch, 09.12.2026, 11:10:07 (MEZ) |
| Aufruf | `./scripts/test.sh test-images/beispiel.jpg` |
| Ergebnis | ✔ bestanden |

## Ausgangslage

Service ist installiert. Die Testdatei `beispiel.jpg` ist ein Porträtfoto von Donald Trump (der Dateiname ist wie im Screenshot, das Foto liegt aus Urheberrechtsgründen nicht im Repo).

## Erwartetes Resultat

Die Person wird mit hoher MatchConfidence erkannt, es gibt keine unbekannten Gesichter.

## Tatsächliches Resultat

Erkannt wird **Donald Trump** mit **100 %** MatchConfidence, unbekannte Gesichter: 0. Das Ergebnis liegt als `beispiel.jpg.json` im Out-Bucket.

![Testfall 1: Ausgabe von test.sh](images/test1-terminal.png)

*Abbildung: Terminal mit Uhrzeit und Ausgabe von `test.sh` für Testfall 1.*

## Fazit

Bestanden. Der gesamte Ablauf (Upload, Trigger, Rekognition, JSON, Ausgabe) funktioniert. Massnahmen am Service sind nicht nötig. **Empfehlung:** Für Vorführungen ein Foto mit klar erkennbarem, frontalem Gesicht verwenden. Die MatchConfidence ist ein Hinweis von Rekognition, kein Beweis.

---

[Übersicht](README.md) · [Testfall 2 →](testfall-2.md)
