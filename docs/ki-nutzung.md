# KI-Nutzung

Transparente Deklaration der eingesetzten KI-Tools pro Komponente.
Die Spalte «Selbst angepasst» wird von der jeweils verantwortlichen Person ausgefüllt.

| Komponente | KI-Tool | Wofür | Umfang | Selbst angepasst |
|---|---|---|---|---|
| Repo-Skelett (`.gitignore`, `.gitattributes`, Ordnerstruktur) | Claude Code (Anthropic) | Grundstruktur anlegen | Vollständig erzeugt | TODO |
| `config.env` | Claude Code (Anthropic) | Skelett mit Variablennamen | Skelett erzeugt | TODO |
| `scripts/init.sh` | Claude Code (Anthropic) | Skript für Buckets, Lambda, Berechtigung und Trigger geschrieben und kommentiert | Vollständig erzeugt, mit simulierter AWS-CLI geprüft | TODO (auf dem Learner Lab testen und Änderungen eintragen) |
| `scripts/test.sh` | Claude Code (Anthropic) | Skript für Upload, Warten, Download und Auswertung mit jq geschrieben und kommentiert | Vollständig erzeugt, mit simulierter AWS-CLI geprüft | TODO (im Learner Lab testen und Änderungen eintragen) |
| `lambda/index.mjs` | Claude Code (Anthropic) | Lambda mit Rekognition-Aufruf, JSON-Ausgabe und Fehlerbehandlung geschrieben und kommentiert | Vollständig erzeugt, mit simuliertem SDK geprüft | TODO (im Learner Lab testen und Änderungen eintragen) |
| `README.md` | Claude Code (Anthropic) | Dokumentation mit Architektur, Inbetriebnahme, Verwendung | Entwurf erzeugt | TODO |
| `docs/aufgabenverteilung.md`, `docs/testprotokoll.md` | Claude Code (Anthropic) | Vorlagen | Vorlagen erzeugt, Inhalt (Tests, Reflexion) folgt von uns | TODO |

Weitere KI-Nutzung wird hier laufend ergänzt.
