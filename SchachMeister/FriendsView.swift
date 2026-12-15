import SwiftUI

struct FriendsView: View {
    @EnvironmentObject var speech: SpeechManager

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("👥 Mit Freunden spielen").font(.title3.bold()).foregroundColor(.white)
                            Text("Es gibt zwei Wege. Beide sind kostenlos und brauchen keinen Account.")
                                .foregroundColor(.white.opacity(0.85))
                        }
                    }
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("1. Zusammen an einem iPhone").font(.headline).foregroundColor(Theme.accent)
                            Text("Ihr sitzt nebeneinander. Gehe unten auf „Spielen“, wähle „Freund am iPhone“, trage eure Namen ein und startet. Ihr zieht abwechselnd. Mit „Brett drehen“ sieht jeder seine Figuren von seiner Seite.")
                                .foregroundColor(.white)
                        }
                    }
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("2. Fernspiel per Zug-Code").font(.headline).foregroundColor(Theme.accent)
                            Text("Ihr seid an verschiedenen Orten. So geht es:\n\n1. Gehe auf „Spielen“ und wähle „Freund per Code“.\n2. Mache deinen Zug.\n3. Unten erscheint ein Code. Tippe auf „Code kopieren“ oder „Code teilen“ und schicke ihn deinem Freund, zum Beispiel per WhatsApp.\n4. Dein Freund öffnet die App, wählt „Freund per Code“, fügt den Code ein und tippt auf „Code laden“.\n5. Er macht seinen Zug und schickt dir den neuen Code zurück.\n\nSo spielt ihr Zug für Zug, wie früher Fernschach per Brief – nur schneller.")
                                .foregroundColor(.white)
                        }
                    }
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Ehrlich gesagt").font(.headline).foregroundColor(Theme.accent)
                            Text("Live-Online wie bei großen Schach-Websites geht ohne Server nicht. Diese App hat bewusst keinen Server: Sie ist komplett kostenlos, braucht keinen Account und speichert nichts über dich im Internet. Das Code-Spiel funktioniert dafür immer und überall.")
                                .foregroundColor(.white)
                        }
                    }
                    SpeechBar()
                    Button("🔊 Erklärung vorlesen") {
                        speech.speakNow("Mit Freunden spielen geht auf zwei Wegen. Erstens: zusammen an einem iPhone, abwechselnd ziehen. Zweitens: Fernspiel per Code. Du machst einen Zug, schickst den Code an deinen Freund, er lädt ihn, zieht und schickt den neuen Code zurück.")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accent)
                    .foregroundColor(.black)
                }
                .padding()
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Freunde")
        }
    }
}

struct SettingsView: View {
    @EnvironmentObject var speech: SpeechManager
    @EnvironmentObject var progress: ProgressStore

    var body: some View {
        Form {
                Section("Männliche Stimme (iOS-Stimme, kein eSpeak)") {
                    Picker("Stimme", selection: $speech.selectedVoiceID) {
                        ForEach(SpeechManager.germanVoices, id: \.identifier) { voice in
                            Text(voice.name).tag(voice.identifier)
                        }
                    }
                    Text("Aktuelle Stimme: \(speech.currentVoiceName). Empfohlen ist eine männliche Stimme wie „Markus“.")
                        .font(.subheadline)
                    Button("Stimme testen") { speech.testVoice() }
                    Toggle("Automatisch vorlesen", isOn: $speech.autoSpeak)
                    VStack(alignment: .leading) {
                        Text("Sprechtempo: \(Int(speech.rate * 100)) %")
                        Slider(value: $speech.rate, in: 0.35...0.65, step: 0.01)
                    }
                }
                Section("Spiel") {
                    Toggle("Mögliche Züge anzeigen", isOn: $progress.showLegalMoves)
                    Toggle("Warnen, wenn eine Figur hängt", isOn: $progress.warnOnBlunder)
                    Picker("Uhr", selection: $progress.clockMinutes) {
                        Text("Ohne Uhr").tag(0)
                        Text("3 Minuten").tag(3)
                        Text("5 Minuten").tag(5)
                        Text("10 Minuten").tag(10)
                    }
                }
                Section("Dein Fortschritt") {
                    Text("Level \(progress.level): \(progress.levelName)")
                    Text("\(progress.data.xp) XP · ⭐ \(progress.stars) Sterne · 🔥 \(progress.data.streak) Tage Serie")
                    if let rating = progress.data.assessmentRating {
                        Text("Einstufung: \(rating) (\(progress.data.assessmentLevel ?? ""))")
                    }
                    Text("Alles wird nur auf deinem iPhone gespeichert. Kein Account, keine Werbung, keine Kosten.")
                        .font(.subheadline)
                }
                Section("Über die App") {
                    Text("Schach Meister Version 2.0: Rätsel-Bereich mit etwa 500 Rätseln, Lern-Bereich mit Einschätzung und persönlichem Plan, Partie-Analyse, Spielen gegen Bots und mit Freunden am iPhone oder per Code.")
                        .font(.subheadline)
                    Text("Rätsel-Wertung: \(progress.data.puzzleRating) · Serie: \(progress.data.puzzleStreak) · Analysen: \(progress.data.analysesDone)")
                        .font(.subheadline)
                    Text("Alle 7 Tage erneuern: AltStore öffnen, My Apps, Refresh All. PC an, AltServer läuft, gleiches WLAN. App nicht löschen, Fortschritt bleibt.")
                        .font(.subheadline)
                    Text("Schach-Meister: Spielen gegen Bots, mit Freunden am iPhone oder per Code, und ein Trainingsmodus, der dich jeden Tag besser macht.")
                        .font(.subheadline)
                }
            }
        .scrollContentBackground(.hidden)
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Einstellungen")
    }
}
