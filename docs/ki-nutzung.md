# KI-Nutzung

Eingesetztes Tool: **Claude Code (Anthropic)** als Programmierassistent im Chat.

## Rollen

| Wer | Aufgaben |
|---|---|
| **KI (Claude Code)** | Code-Entwürfe für `init.sh`, `test.sh` und die Lambda, Entwürfe für die Dokumentation, Beratung bei der Fehlersuche |
| **Team** | Projektplan, Einrichtung und Betrieb im Learner Lab, Durchführung und Bewertung der Tests, Git-Verwaltung, Verantwortung für das Ergebnis |

## Pro Komponente

| Komponente | Umfang der KI | Eigener Beitrag des Teams |
|---|---|---|
| `config.env`, `.gitignore`, `.gitattributes`, Repo-Struktur | Von Claude erstellt | Struktur nach unserem Projektplan; Runtime `nodejs22.x` im Learner Lab geprüft |
| `scripts/init.sh` | Von Claude geschrieben, mit simulierter AWS-CLI geprüft | Im Learner Lab ausgeführt, zweiter Lauf zur Prüfung der Wiederholbarkeit |
| `scripts/test.sh` | Von Claude geschrieben, mit simulierter AWS-CLI geprüft | Mit eigenen Fotos im Learner Lab getestet |
| `lambda/index.mjs` | Von Claude geschrieben, mit simuliertem SDK geprüft | Im Learner Lab mit Rekognition getestet |
| `README.md`, `docs/` | Entwürfe von Claude | Inhalte werden vom Team geprüft und ergänzt |
| `docs/testprotokoll.md` | Text von Claude aus unseren Screenshots formuliert | Tests selbst durchgeführt, Screenshots selbst gemacht, Ergebnisse geprüft |

Bis zum Stand vom 09.12.2026 haben wir am KI-Code noch nichts geändert. Spätere Anpassungen tragen wir
hier nach.

## Ohne KI (Team)

- AWS Learner Lab starten, AWS CLI und Credentials auf den eigenen Rechnern einrichten
- Testfälle auswählen und im Learner Lab durchführen (Screenshots und Testprotokoll folgen)
- GitHub-Verwaltung, Commits mit den eigenen Konten

Zusätzlich hat Claude bei der Fehlersuche (AWS CLI, Credentials, Git/GitHub) beraten. Die Befehle wurden von uns ausgeführt.
