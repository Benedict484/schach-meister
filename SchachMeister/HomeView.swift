import SwiftUI

/// Startseite mit großen Knöpfen: Rätsel, Lernen, Spielen, Freunde.
struct HomeView: View {
    @EnvironmentObject var speech: SpeechManager
    @EnvironmentObject var progress: ProgressStore
    @Binding var selectedTab: Int

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    Card {
                        VStack(spacing: 8) {
                            Text("♟️ Schach Meister")
                                .font(.largeTitle.bold()).foregroundColor(.white)
                            Text("Version 2.0 · Level \(progress.level): \(progress.levelName)")
                                .foregroundColor(Theme.accent).font(.headline)
                            HStack(spacing: 16) {
                                Text("⭐ \(progress.stars)").foregroundColor(.white)
                                Text("🔥 \(progress.data.streak) Tage").foregroundColor(.white)
                                Text("🧩 \(progress.data.puzzleRating)").foregroundColor(.white)
                            }
                            .font(.headline)
                            if let rating = progress.data.assessmentRating {
                                Text("Deine Einschätzung: \(rating) (\(progress.data.assessmentLevel ?? ""))")
                                    .foregroundColor(.white.opacity(0.8)).font(.subheadline)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }

                    bigButton(icon: "🧩", title: "Rätsel", tab: 1,
                              detail: "\(PuzzlePool.all.count) Rätsel. Knopf drücken, der Reihe nach lösen. Wertung \(progress.data.puzzleRating), Serie 🔥 \(progress.data.puzzleStreak).")
                    bigButton(icon: "🎓", title: "Lernen", tab: 2,
                              detail: "Die Stimme bringt dir alles bei: Taktik, Eröffnung, Endspiel, Partien analysieren. Angepasst an deine Stärken und Schwächen.")
                    bigButton(icon: "👑", title: "Spielen", tab: 3,
                              detail: "Gegen 8 Bots von 400 bis 2400. Danach Partie analysieren und aus Fehlern lernen.")
                    bigButton(icon: "👥", title: "Freunde", tab: 4,
                              detail: "Zusammen an einem iPhone oder Fernspiel per Zug-Code.")

                    Card {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("📅 Heute").font(.headline).foregroundColor(.white)
                            ForEach(LearningStrategy.dailyTasks(progress: progress), id: \.id) { task in
                                HStack(spacing: 8) {
                                    Image(systemName: progress.isDailyDone(task.id)
                                          ? "checkmark.circle.fill" : "circle")
                                        .foregroundColor(progress.isDailyDone(task.id) ? .green : .white.opacity(0.5))
                                    Text(task.title).foregroundColor(.white).font(.subheadline)
                                    Spacer()
                                }
                            }
                            Text("Abhaken kannst du im Lern-Bereich.")
                                .font(.caption).foregroundColor(.white.opacity(0.65))
                        }
                    }

                    Card {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("🔄 Alle 7 Tage erneuern").font(.headline).foregroundColor(.white)
                            Text("Apple erlaubt die kostenlose App immer für 7 Tage. Dann: PC an, AltServer läuft, gleiches WLAN, auf dem iPhone AltStore öffnen → „My Apps“ → „Refresh All“. Fortschritt bleibt. Geht WLAN nicht, iPhone kurz per Kabel an den PC.")
                                .foregroundColor(.white.opacity(0.88)).font(.subheadline)
                        }
                    }

                    NavigationLink {
                        SettingsView()
                    } label: {
                        HStack {
                            Text("⚙️ Einstellungen (Stimme, Tempo, Uhr)")
                                .foregroundColor(.white).font(.headline)
                            Spacer()
                            Image(systemName: "chevron.right").foregroundColor(.white.opacity(0.5))
                        }
                        .padding()
                        .background(Theme.card)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }

                    SpeechBar()
                }
                .padding()
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Start")
        }
    }

    private func bigButton(icon: String, title: String, tab: Int, detail: String) -> some View {
        Button {
            selectedTab = tab
        } label: {
            HStack(spacing: 14) {
                Text(icon).font(.system(size: 40))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.title2.bold()).foregroundColor(.white)
                    Text(detail)
                        .foregroundColor(.white.opacity(0.82))
                        .font(.subheadline)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(Theme.accent)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16)
                .stroke(Theme.accent.opacity(0.35), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
