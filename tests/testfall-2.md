[← README](../README.md) · [Testprotokoll](README.md)

# Testfall 2 – Mehrere bekannte Personen

| Angabe | Wert |
|---|---|
| Testperson | Johannes |
| Zeitpunkt | Mittwoch, 09.12.2026, 11:10:40 (MEZ) |
| Aufruf | `./scripts/test.sh test-images/mehrere-personen.jpg` |
| Ergebnis | ✔ bestanden |

## Ausgangslage

Service ist installiert. Die Testdatei `mehrere-personen.jpg` ist ein Foto mit mehreren bekannten Personen (erkannt werden Tom Holland, Zendaya und eine dritte Person, siehe unten). Das Foto liegt aus Urheberrechtsgründen nicht im Repo.

## Erwartetes Resultat

Alle bekannten Personen werden mit Name und MatchConfidence ausgegeben.

## Tatsächliches Resultat

Es werden drei Personen erkannt, unbekannte Gesichter: 0.

| Name | MatchConfidence |
|---|---|
| Tom Holland | 99,99 % |
| Zendaya | 99,98 % |
| Jimmy Hansra | 83,56 % |

![Testfall 2: Ausgabe von test.sh](images/test2-terminal.png)

*Abbildung: Terminal mit Uhrzeit und Ausgabe von `test.sh` für Testfall 2.*

## Fazit

Bestanden. Mehrere Personen auf einem Foto werden erkannt und einzeln ausgegeben. Die dritte Erkennung hat mit 83,56 % eine deutlich tiefere MatchConfidence als die beiden anderen. **Empfehlung:** Treffer mit tieferen Werten (z. B. unter 90 %) von Hand prüfen.

---

[← Testfall 1](testfall-1.md) · [Übersicht](README.md) · [Testfall 3 →](testfall-3.md)
