# Buddy

Ein kleiner Pixel-Begleiter für den Windows-Desktop: chillt unten am Bildschirmrand, will gefüttert und gestreichelt werden und kann auf Wunsch Claude Fragen stellen.

> Inoffizielles Fanprojekt, nicht von Anthropic.

## Download
[Buddy für Windows herunterladen](https://github.com/Wevve-T3Code/buddy/releases/latest/download/ClaudePet.zip). Entpacke `ClaudePet.zip` und starte `ClaudePet.exe`. Anleitung: [LIESMICH.txt](LIESMICH.txt).

Du suchst den kleinen Kollegen mit der Peitsche für Windows, macOS und Linux? Den findest du bei [Whip Buddy](https://github.com/Wevve-T3Code/whip-buddy).

## Bedienung
- Linksklick = streicheln, ziehen = herumtragen
- Rechtsklick = Menü (Sprache Deutsch/English, „Mit Windows starten“)
- Tray-Icon = Pet-Manager

## Claude fragen
Nutzt entweder das angemeldete **Claude Code** auf dem PC (ohne Werkzeuge, nur Text) oder einen **API-Schlüssel**. Der Schlüssel wird per Windows-DPAPI verschlüsselt in `claude-key.dat` neben der exe gespeichert und nur an `api.anthropic.com` geschickt.

## Was das Programm auf dem PC tut
- Spielstand: `pet-state.json` neben der exe
- Fehlerlog: `%TEMP%\claudepet-errors.log`
- Autostart nur, wenn man ihn im Menü einschaltet (`HKCU\...\CurrentVersion\Run`, Eintrag `ClaudePet`); Ausschalten entfernt ihn wieder.

## Quelltext
`ClaudePet.ps1` ist das komplette Programm (PowerShell + WPF). Die exe ist dieses Skript, mit PS2EXE verpackt. Direkt starten:
```powershell
powershell -ExecutionPolicy Bypass -File .\ClaudePet.ps1
```
