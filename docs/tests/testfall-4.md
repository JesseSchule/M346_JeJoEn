[← README](../../README.md) · [Testprotokoll](../testprotokoll.md)

# Testfall 4 – Ungültige Datei

| Angabe | Wert |
|---|---|
| Testperson | Johannes |
| Zeitpunkt | Mittwoch, 09.12.2026, 11:12:17 (MEZ) |
| Aufruf | `./scripts/test.sh /tmp/kaputt.jpg` |
| Ergebnis | ✔ bestanden |

## Ausgangslage

Service ist installiert. Die Datei `/tmp/kaputt.jpg` enthält nur den Text «kein bild», ist also kein gültiges Bild, hat aber die Endung `.jpg`.

## Erwartetes Resultat

Die Lambda meldet den Fehler, `test.sh` zeigt eine verständliche Fehlermeldung und wartet nicht bis zum Timeout.

## Tatsächliches Resultat

`test.sh` gibt aus: `FEHLER: Lambda meldet: InvalidImageFormatException: Request has invalid image format`. Das Skript bricht danach ab. Das Ergebnis ist schon vor dem Timeout eingetroffen.

![Testfall 4: Ausgabe von test.sh](../images/test4-terminal.png)

*Abbildung: Terminal mit Uhrzeit und Ausgabe von `test.sh` für Testfall 4.*

## Fazit

Bestanden. Die Fehlerbehandlung der Lambda funktioniert: Der Fehler landet als JSON im Out-Bucket, `test.sh` zeigt ihn an. Massnahmen sind nicht nötig.

---

[← Testfall 3](testfall-3.md) · [Übersicht](../testprotokoll.md)
