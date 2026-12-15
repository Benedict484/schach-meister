import Combine
import Foundation
import SwiftUI

/// Ein wichtiger Moment aus der Partie-Analyse.
struct AnalysisMoment: Identifiable {
    var id: Int { moveNumber }
    var moveNumber: Int          // Halbzug-Index (0-basiert)
    var fenBefore: String
    var playedSAN: String
    var bestSAN: String
    var bestUCI: String
    var loss: Int                // Centibauern, die der Zug gekostet hat
    var kind: String             // "Guter Zug", "Fehler", "Grober Fehler"
    var explanation: String
}

struct GameAnalysis {
    var moments: [AnalysisMoment] = []   // die 3 wichtigsten
    var goodMoves = 0
    var mistakes = 0
    var blunders = 0
    var summary = ""
}

/// Analysiert eine Partie mit der Engine: gute Züge, Fehler, grobe Fehler.
enum GameAnalyzer {
    static func analyze(movesUCI: [String], playerColor: PieceColor) -> GameAnalysis {
        var result = GameAnalysis()
        var state = GameState.initial
        var allMoments: [AnalysisMoment] = []

        for (index, uci) in movesUCI.enumerated() {
            guard let played = Move.fromUCI(uci),
                  state.legalMoves().contains(played) else { break }

            if state.turn == playerColor {
                let ranked = Engine.rankedMoves(state, depth: 2)
                if let best = ranked.first,
                   let playedEntry = ranked.first(where: { $0.move == played }) {
                    let loss = max(0, best.score - playedEntry.score)
                    let playedSAN = state.san(for: played)
                    let bestSAN = state.san(for: best.move)
                    let kind: String
                    if loss < 60 {
                        kind = "Guter Zug"
                        result.goodMoves += 1
                    } else if loss < 250 {
                        kind = "Fehler"
                        result.mistakes += 1
                    } else {
                        kind = "Grober Fehler"
                        result.blunders += 1
                    }
                    if loss >= 120 {
                        let explanation: String
                        if let victim = state.applying(played).board[played.to],
                           victim.color == playerColor {
                            explanation = "Hier hast du \(playedSAN) gespielt. Besser wäre \(bestSAN) gewesen. \(Engine.explain(move: best.move, in: state))"
                        } else {
                            explanation = "Hier hast du \(playedSAN) gespielt und damit viel verloren. Besser wäre \(bestSAN) gewesen. \(Engine.explain(move: best.move, in: state)) Merke dir den Blunder-Check: Hängt eine Figur? Was antwortet der Gegner?"
                        }
                        allMoments.append(AnalysisMoment(
                            moveNumber: index,
                            fenBefore: state.fen,
                            playedSAN: playedSAN,
                            bestSAN: bestSAN,
                            bestUCI: best.move.uci,
                            loss: loss,
                            kind: kind,
                            explanation: explanation))
                    }
                }
            }
            state = state.applying(played)
        }

        result.moments = Array(allMoments.sorted { $0.loss > $1.loss }.prefix(3))
            .sorted { $0.moveNumber < $1.moveNumber }

        if result.blunders == 0 && result.mistakes == 0 {
            result.summary = "Starke Partie! Keine groben Fehler. \(result.goodMoves) gute Züge. Weiter so, jetzt gegen einen stärkeren Bot."
        } else if result.blunders > 0 {
            result.summary = "Du hattest \(result.goodMoves) gute Züge, aber \(result.blunders) grobe Fehler. Schau dir die drei wichtigsten Momente an. Aus jedem Fehler macht die App eine Übung für dich."
        } else {
            result.summary = "Gute Partie mit \(result.goodMoves) guten Zügen und \(result.mistakes) kleineren Fehlern. Die wichtigsten Momente siehst du unten."
        }
        return result
    }
}

/// Analyse-Ansicht: Zusammenfassung + 3 Momente am Brett + Übungen daraus.
struct AnalysisView: View {
    @EnvironmentObject var speech: SpeechManager
    @EnvironmentObject var progress: ProgressStore

    var movesUCI: [String]
    var playerColor: PieceColor

    @State private var analysis: GameAnalysis? = nil
    @State private var analyzing = true
    @State private var selectedMoment: AnalysisMoment? = nil
    @State private var boardState: GameState = .initial
    @State private var showBestMove = false
    @State private var savedExercises = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if analyzing {
                    Card {
                        VStack(spacing: 10) {
                            ProgressView().tint(Theme.accent)
                            Text("Die Engine schaut sich deine Partie an …")
                                .foregroundColor(.white)
                        }
                        .frame(maxWidth: .infinity)
                    }
                } else if let analysis {
                    summaryCard(analysis)
                    if let moment = selectedMoment {
                        momentCard(moment)
                    }
                    ForEach(analysis.moments) { moment in
                        momentRow(moment)
                    }
                    if !analysis.moments.isEmpty {
                        Button(savedExercises ? "✅ Übungen gespeichert" : "🧩 Aus meinen Fehlern Übungen machen") {
                            saveExercises(analysis)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.accent)
                        .foregroundColor(.black)
                        .disabled(savedExercises)
                    }
                }
                SpeechBar()
            }
            .padding()
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Partie-Analyse")
        .onAppear { runAnalysis() }
    }

    private func summaryCard(_ analysis: GameAnalysis) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("🔍 Deine Partie-Analyse")
                    .font(.title3.bold()).foregroundColor(.white)
                HStack(spacing: 16) {
                    Text("✅ \(analysis.goodMoves) gut").foregroundColor(.green)
                    Text("⚠️ \(analysis.mistakes) Fehler").foregroundColor(.orange)
                    Text("❌ \(analysis.blunders) grob").foregroundColor(.red)
                }
                .font(.headline)
                Text(analysis.summary).foregroundColor(.white.opacity(0.92))
                Button("🔊 Zusammenfassung vorlesen") {
                    speech.speakNow(analysis.summary)
                }
                .buttonStyle(.bordered)
                .tint(Theme.accent)
            }
        }
    }

    private func momentRow(_ moment: AnalysisMoment) -> some View {
        Button {
            selectedMoment = moment
            boardState = GameState(fen: moment.fenBefore) ?? .initial
            showBestMove = false
            speech.say("Zug \(moment.moveNumber / 2 + 1). \(moment.explanation)")
        } label: {
            Card {
                HStack(spacing: 10) {
                    Text(moment.kind == "Grober Fehler" ? "❌" : "⚠️")
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Zug \(moment.moveNumber / 2 + 1): \(moment.playedSAN) statt \(moment.bestSAN)")
                            .foregroundColor(.white).font(.headline)
                        Text(moment.kind).foregroundColor(.orange).font(.subheadline)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundColor(.white.opacity(0.5))
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func momentCard(_ moment: AnalysisMoment) -> some View {
        VStack(spacing: 12) {
            BoardView(state: boardState,
                      orientation: playerColor,
                      hintMove: showBestMove ? Move.fromUCI(moment.bestUCI) : nil,
                      showLegalMoves: false) { _ in }
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    Text(moment.explanation).foregroundColor(.white.opacity(0.92))
                    HStack(spacing: 10) {
                        Button(showBestMove ? "Besserer Zug: \(moment.bestSAN)" : "👀 Besseren Zug zeigen") {
                            showBestMove = true
                            if let best = Move.fromUCI(moment.bestUCI),
                               boardState.legalMoves().contains(best) {
                                boardState = boardState.applying(best)
                            }
                            speech.say("Der bessere Zug ist \(moment.bestSAN). \(moment.explanation)")
                        }
                        Button("↩️ Stellung zurück") {
                            boardState = GameState(fen: moment.fenBefore) ?? .initial
                            showBestMove = false
                        }
                    }
                    .buttonStyle(.bordered)
                    .tint(Theme.accent)
                }
            }
        }
    }

    private func saveExercises(_ analysis: GameAnalysis) {
        for moment in analysis.moments {
            progress.addCustomPuzzle(fen: moment.fenBefore,
                                     solution: moment.bestUCI,
                                     explanation: moment.explanation)
        }
        savedExercises = true
        speech.say("Gespeichert. Diese Stellungen kommen jetzt im Rätsel-Bereich als Übung wieder, bis du sie kannst.")
    }

    private func runAnalysis() {
        guard analysis == nil else { return }
        let moves = movesUCI
        let color = playerColor
        DispatchQueue.global(qos: .userInitiated).async {
            let result = GameAnalyzer.analyze(movesUCI: moves, playerColor: color)
            DispatchQueue.main.async {
                analysis = result
                analyzing = false
                progress.data.analysesDone += 1
                progress.recordArea(Areas.analysis, correct: result.blunders == 0)
                if result.blunders > 0 {
                    progress.recordArea(Areas.basics, correct: false)
                }
                // Übungen aus Fehlern automatisch anlegen.
                for moment in result.moments {
                    progress.addCustomPuzzle(fen: moment.fenBefore,
                                             solution: moment.bestUCI,
                                             explanation: moment.explanation)
                }
                savedExercises = !result.moments.isEmpty
                speech.say(result.summary)
            }
        }
    }
}
