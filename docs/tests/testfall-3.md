[← README](../../README.md) · [Testprotokoll](../testprotokoll.md)

# Testfall 3 – Keine bekannte Person

| Angabe | Wert |
|---|---|
| Testperson | Johannes |
| Zeitpunkt | Mittwoch, 09.12.2026, 11:11:32 (MEZ) |
| Aufruf | `./scripts/test.sh test-images/zweite-person.jpg` |
| Ergebnis | ✔ bestanden |

## Ausgangslage

Service ist installiert. Testfoto `zweite-person.jpg` zeigt eine Person, die Rekognition nicht als bekannte Persönlichkeit erkennt.

## Erwartetes Resultat

Leeres Ergebnis ohne Absturz, `test.sh` meldet, dass keine bekannte Person erkannt wurde.

## Tatsächliches Resultat

`test.sh` gibt «Keine bekannte Person erkannt.» aus, unbekannte Gesichter: 1. In der JSON-Datei ist `CelebrityFaces` leer, das Gesicht steht unter `UnrecognizedFaces`.

![Testfall 3: Ausgabe von test.sh](../images/test3-terminal.png)

*Abbildung: Terminal mit Uhrzeit und Ausgabe von `test.sh` für Testfall 3.*

## Fazit

Bestanden. Das Fehlen eines Treffers führt zu keinem Fehler, das Gesicht wird als unbekannt gezählt. Massnahmen sind nicht nötig.

---

[← Testfall 2](testfall-2.md) · [Übersicht](../testprotokoll.md) · [Testfall 4 →](testfall-4.md)
