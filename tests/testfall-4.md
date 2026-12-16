[← README](../README.md) · [Testprotokoll](README.md)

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

![Testfall 4: Ausgabe von test.sh](images/test4-terminal.png)

*Abbildung: Terminal mit Uhrzeit und Ausgabe von `test.sh` für Testfall 4.*

## Fazit

Bestanden. Die Fehlerbehandlung der Lambda funktioniert: Der Fehler landet als JSON im Out-Bucket, `test.sh` zeigt ihn an. Massnahmen sind nicht nötig. **Empfehlung:** `test.sh` prüft nur die Endung, nicht den Inhalt der Datei. Eine zusätzliche Prüfung vor dem Upload (z. B. mit `file --mime-type`) wäre möglich. Wir haben bewusst darauf verzichtet, damit die Fehlerbehandlung der Lambda getestet werden kann.

---

[← Testfall 3](testfall-3.md) · [Übersicht](README.md)
