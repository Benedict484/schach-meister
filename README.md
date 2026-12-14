# Schach-Meister (iOS, SwiftUI)

Native iOS-Schach-App für Benedict: gegen 8 Bots (400–2400), mit Freunden
an einem iPhone oder per Zug-Code, Trainingsmodus mit Einstufungstest,
66 Lektionen, 122 geprüften Rätseln, Tag-1-Plan, Tagesplan,
Wiederholungssystem (Spaced Repetition), XP/Level/Sterne/Streak und
männlicher deutscher iOS-Stimme (AVSpeechSynthesizer, kein eSpeak).
Der gesprochene Text steht immer in einer Leiste unter dem Brett.

## Installation (Windows, kostenlos, ohne Mac)

Siehe **ANLEITUNG-WINDOWS.md** oder **START-HIER.html** (Doppelklick).
Kurz: GitHub Actions baut per Knopfdruck die IPA (`.github/workflows/build-ipa.yml`,
`workflow_dispatch`), AltStore installiert sie auf dem iPhone.
Nur beim ersten Mal Kabel, danach Erneuerung alle 7 Tage über WLAN.

## Projekt

- `SchachMeister.xcodeproj` – Xcode-Projekt (iOS 17+, SwiftUI, Bundle-ID `de.benedict.schachmeister`)
- `SchachMeister/` – Swift-Quellcode und Assets (App-Icon 1024×1024)
- `Tools/pruefe_projekt.py` – Prüfskript (Struktur + Rätsellösungen, läuft ohne Xcode)

Hinweis: Erstellt auf einer Linux-Maschine ohne Xcode; dort nicht kompiliert.
Der erste echte Build läuft über GitHub Actions auf einem Mac-Runner.
