# Aufgabenverteilung

Gruppe **JeJoEn**: Jesse, Johannes, Enes. Abgabe: Mittwoch, 23.12.2026, 23:59 (Link per Teams an die Lehrperson). Projektprüfung: Mittwoch, 06.01.2027.

«Verantwortlich» heisst: Die Person testet ihren Bereich im Learner Lab, passt ihn an, committet
ihn mit dem eigenen GitHub-Account und kann ihn in der Einzelprüfung am 06.01.2027 erklären.
Alle drei müssen am Schluss aber **jede** Komponente verstehen.

## Verteilung

| Bereich | Verantwortlich | Review |
|---|---|---|
| Infrastruktur: `scripts/init.sh`, `config.env` | Johannes | Jesse |
| Lambda: `lambda/index.mjs` | Jesse | Enes |
| Test: `scripts/test.sh`, `test-images/` | Enes | Johannes |

Zusätzlich hat jede Person einen Teil der Dokumentation:

| Dokumentation | Verantwortlich |
|---|---|
| `README.md`: Architektur, Ausgangslage, Inbetriebnahme, Konfiguration | Johannes |
| [Testprotokoll](testprotokoll.md) inkl. Screenshots, `README.md`: Verwendung | Enes |
| [KI-Nutzung](ki-nutzung.md), dieses Dokument, Abnahmetest nach Phase 5 | Jesse |

Den **Abnahmetest** (frischer Lauf nur nach dem README in einem neuen Learner Lab) macht Jesse,
weil er nicht an den Skripten gearbeitet hat und das README wie die Lehrperson liest.

## Zeitplan

| Phase | Bis | Ziel | Stand |
|---|---|---|---|
| Setup | 03.12. | Repo, Rollen, Learner Lab bei allen lauffähig | Repo-Skelett am 09.12. |
| Technischer Durchstich | 05.12. | `init.sh` legt Buckets, Lambda, Trigger an | `init.sh` am 09.12. erstmals im Learner Lab ausgeführt |
| Funktion | 10.12. | Lambda und `test.sh` funktionieren | Am 09.12. im Learner Lab getestet (bekannte Person, mehrere Personen, unbekanntes Gesicht) |
| Härten | 13.12. | Skripte mehrfach ausführbar, Namen konfigurierbar | offen |
| Tests & Doku | 18.12. | ≥ 3 Testfälle mit Screenshots, Doku komplett | offen |
| Abnahme | 22.12. | Frischer Testlauf nur nach README, Lücken schliessen | offen |
| Abgabe | 23.12. | Repo-Link per Teams an die Lehrperson, danach keine Commits mehr | offen |

## Reflexion

TODO – wird am Ende gemeinsam geschrieben (was lief gut, was nicht, was würden wir anders machen).
