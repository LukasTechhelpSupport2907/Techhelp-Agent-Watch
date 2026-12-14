# Techhelp Support Assistent – Installation

## Installation
1. ZIP-Datei vollständig entpacken.
2. Den Ordner `TechhelpSupportAssistent` öffnen.
3. Rechtsklick auf `Installieren.ps1` → „Mit PowerShell ausführen“.
4. Falls Windows nachfragt, die Ausführung für diese lokale Installation erlauben.
5. Beim nächsten Windows-Login startet der Assistent und wartet auf einen Befehl. Andere Programme werden nicht automatisch gestartet.

Die Installation kopiert die Dateien nach:
`%LOCALAPPDATA%\TechhelpSupportAssistent`
Eine bereits vorhandene `config.json` bleibt bei einer erneuten Installation erhalten.

## Gemini einrichten
1. Öffne `%LOCALAPPDATA%\TechhelpSupportAssistent\config.json` mit Editor.
2. Trage deinen Gemini-API-Schlüssel zwischen die Anführungszeichen bei `GeminiApiKey` ein.
3. Speichern und den Assistenten neu starten.

Der voreingestellte Modellname ist `gemini-3.8-flash`. Modellverfügbarkeit und kostenlose Kontingente können sich ändern. Der API-Schlüssel bleibt lokal in deiner Windows-Konfigurationsdatei. Teile ihn nicht mit anderen.

## Befehle
- `hilfe`
- `status`
- `programme`
- `projekte`
- `browser`
- `vscode`
- `agenten`
- `ki <deine Frage>`
- `beenden`

Mit `programme` oder zum Beispiel `öffne vscode` startest du Programme gezielt. `agenten` öffnet Techhelp Agent Watch.

## Techhelp Agent Watch
Der Monitor zeigt lokal erkannte CLI-Prozesse von Claude Code, Codex CLI, Cursor Agent, Gemini CLI, Antigravity, OpenCode und Aider. Bei Prozessstart und -ende zeigt er eine Windows-Benachrichtigung. Er braucht weder API-Schlüssel noch Kontoanmeldung und liest Prozessbefehlszeilen nur lokal im Arbeitsspeicher; diese werden nicht gespeichert oder übertragen.

Die Erkennung ist best-effort: IDE-Erweiterungen, Sitzungsinhalte und Freigabeaufforderungen werden in dieser ersten Version nicht erkannt. Ein beendeter Prozess bedeutet nicht automatisch, dass eine Aufgabe erfolgreich abgeschlossen wurde. Sitzungswiederaufnahme und Freigabehinweise benötigen spätere, anbieterbezogene Integrationen.

## Sicherheit
Die KI beantwortet Fragen, führt aber keine beliebigen Terminalbefehle aus. Programmstarts erfolgen nur über die fest eingebauten, erlaubten Befehle. Der Agentenmonitor liest nur Prozessinformationen und führt keine Befehle für Agenten aus. Es werden keine Administratorrechte benötigt.

## Autostart entfernen
Drücke `Win + R`, gib `shell:startup` ein und lösche dort
`Techhelp Support Assistent.lnk`.
