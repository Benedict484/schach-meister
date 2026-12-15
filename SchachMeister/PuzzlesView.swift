import SwiftUI

/// Rätsel-Bereich wie bei Chess.com, aber einfach:
/// Ein großer Knopf, die Rätsel kommen der Reihe nach.
/// Die App wählt adaptiv: schwache Bereiche öfter,
/// Schwierigkeit passend zur Rätsel-Wertung.
struct PuzzlesView: View {
    @EnvironmentObject var speech: SpeechManager
    @EnvironmentObject var progress: ProgressStore

    @State private var started = false
    @State private var puzzle: Puzzle? = nil
    @State private var state: GameState = .initial
    @State private var selected: Int? = nil
    @State private var solutionIndex = 0
    @State private var attempts = 0
    @State private var usedHint = false
    @State private var finished = false
    @State private var wasCorrect = false
    @State private var ratingDelta = 0
    @State private var sessionSolved = 0
    @State private var sessionTotal = 0
    @State private var seenIDs: Set<String> = []
    @State private var pendingPromotion: Move? = nil
    @State private var showSolutionMoves = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if !started {
                        startCard
                        strengthsCard
                    } else if let puzzle {
                        puzzleCard(puzzle)
                    }
                    SpeechBar()
                }
                .padding()
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Rätsel")
            .confirmationDialog("Bauer verwandeln in:", isPresented: promotionBinding) {
                Button("Dame") { choosePromotion(.queen) }
                Button("Turm") { choosePromotion(.rook) }
                Button("Läufer") { choosePromotion(.bishop) }
                Button("Springer") { choosePromotion(.knight) }
                Button("Abbrechen", role: .cancel) { pendingPromotion = nil }
            }
        }
    }

    private var promotionBinding: Binding<Bool> {
        Binding(get: { pendingPromotion != nil },
                set: { if !$0 { pendingPromotion = nil } })
    }

    // MARK: Start

    private var startCard: some View {
        Card {
            VStack(spacing: 14) {
                Text("🧩 Rätsel")
                    .font(.largeTitle.bold()).foregroundColor(.white)
                Text("\(PuzzlePool.all.count + progress.data.customPuzzles.count) Rätsel warten auf dich. Du musst nichts aussuchen: Knopf drücken, Rätsel lösen, nächstes Rätsel. Die App merkt sich, was du gut kannst und was du noch üben musst, und passt die Rätsel an dich an.")
                    .foregroundColor(.white.opacity(0.9))
                    .multilineTextAlignment(.center)
                HStack(spacing: 18) {
                    statBox(title: "Wertung", value: "\(progress.data.puzzleRating)")
                    statBox(title: "Serie", value: "🔥 \(progress.data.puzzleStreak)")
                    statBox(title: "Gelöst", value: "\(progress.data.puzzlesSolvedTotal)")
                }
                Button {
                    started = true
                    loadNext()
                } label: {
                    Text("▶️ Rätsel starten")
                        .font(.title3.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
                .foregroundColor(.black)
                Text("Richtig: Wertung steigt. Falsch: Du bekommst einen Hinweis und darfst es noch einmal versuchen. Danach erklärt dir die Stimme die Lösung.")
                    .font(.subheadline)
                    .foregroundColor(.white.opacity(0.75))
                    .multilineTextAlignment(.center)
            }
        }
    }

    private func statBox(title: String, value: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.title3.bold()).foregroundColor(Theme.accent)
            Text(title).font(.caption).foregroundColor(.white.opacity(0.7))
        }
    }

    private var strengthsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Deine Bereiche").font(.headline).foregroundColor(.white)
                ForEach(Areas.all, id: \.self) { area in
                    HStack(spacing: 8) {
                        Text(Areas.symbol(forArea: area))
                        Text(area).foregroundColor(.white).font(.subheadline)
                        Spacer()
                        ProgressView(value: progress.areaScore(area))
                            .tint(Theme.accent)
                            .frame(width: 90)
                        Text(progress.areaLabel(area))
                            .font(.caption.bold())
                            .foregroundColor(Theme.accent)
                            .frame(width: 76, alignment: .trailing)
                    }
                }
                Text("Schwache Bereiche kommen bei den Rätseln öfter, bis sie stark sind.")
                    .font(.caption).foregroundColor(.white.opacity(0.7))
            }
        }
    }

    // MARK: Rätsel spielen

    private func puzzleCard(_ puzzle: Puzzle) -> some View {
        VStack(spacing: 12) {
            Card {
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(puzzle.category)
                            .font(.subheadline.bold()).foregroundColor(Theme.accent)
                        Spacer()
                        Text("Wertung \(progress.data.puzzleRating) · 🔥 \(progress.data.puzzleStreak)")
                            .font(.subheadline).foregroundColor(.white.opacity(0.85))
                    }
                    Text(puzzle.title).font(.headline).foregroundColor(.white)
                    Text(state.turn == .white ? "Weiß zieht. Finde den besten Zug!" : "Schwarz zieht. Finde den besten Zug!")
                        .foregroundColor(.white.opacity(0.85))
                    if sessionTotal > 0 {
                        Text("Diese Runde: \(sessionSolved) von \(sessionTotal) richtig")
                            .font(.caption).foregroundColor(.white.opacity(0.7))
                    }
                }
            }

            BoardView(state: state,
                      orientation: (GameState(fen: puzzle.fen)?.turn) ?? .white,
                      selected: selected,
                      legalTargets: selected.map { state.legalMoves(from: $0).map { $0.to } } ?? [],
                      lastMove: lastPlayedMove,
                      hintMove: showSolutionMoves ? currentSolutionMove : nil,
                      showLegalMoves: progress.showLegalMoves) { square in
                tap(square)
            }

            if finished {
                resultCard(puzzle)
            } else {
                HStack(spacing: 10) {
                    Button("💡 Hinweis") {
                        usedHint = true
                        speech.say(puzzle.hint)
                    }
                    Button("👀 Lösung zeigen") {
                        giveUp(puzzle)
                    }
                }
                .buttonStyle(.bordered)
                .tint(Theme.accent)
            }
        }
    }

    private var lastPlayedMove: Move? {
        guard solutionIndex > 0, let puzzle,
              solutionIndex - 1 < puzzle.solution.count else { return nil }
        return Move.fromUCI(puzzle.solution[solutionIndex - 1])
    }

    private var currentSolutionMove: Move? {
        guard let puzzle, solutionIndex < puzzle.solution.count else { return nil }
        return Move.fromUCI(puzzle.solution[solutionIndex])
    }

    private func resultCard(_ puzzle: Puzzle) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text(wasCorrect ? "✅ Richtig!" : "❌ Nicht ganz.")
                    .font(.title3.bold())
                    .foregroundColor(wasCorrect ? .green : .orange)
                Text("Wertung \(ratingDelta >= 0 ? "+" : "")\(ratingDelta) → jetzt \(progress.data.puzzleRating)")
                    .foregroundColor(Theme.accent).font(.headline)
                Text(puzzle.explanation).foregroundColor(.white.opacity(0.92))
                Button {
                    loadNext()
                } label: {
                    Text("▶️ Nächstes Rätsel")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
                .foregroundColor(.black)
            }
        }
    }

    // MARK: Logik

    private func loadNext() {
        let next = PuzzlePool.next(progress: progress, excludeIDs: seenIDs)
        seenIDs.insert(next.id)
        puzzle = next
        state = GameState(fen: next.fen) ?? .initial
        selected = nil
        solutionIndex = 0
        attempts = 0
        usedHint = false
        finished = false
        wasCorrect = false
        showSolutionMoves = false
        speech.say("\(next.category). \(next.title) \(state.turn == .white ? "Weiß" : "Schwarz") zieht. Finde den besten Zug.")
    }

    private func tap(_ square: Int) {
        guard !finished, let puzzle else { return }
        if let from = selected {
            let candidates = state.legalMoves(from: from).filter { $0.to == square }
            if candidates.count > 1 {
                pendingPromotion = candidates[0]
                return
            }
            if let move = candidates.first {
                check(move, puzzle: puzzle)
                selected = nil
                return
            }
        }
        if let piece = state.board[square], piece.color == state.turn {
            selected = square
        } else {
            selected = nil
        }
    }

    private func choosePromotion(_ type: PieceType) {
        guard let pending = pendingPromotion, let puzzle else { return }
        pendingPromotion = nil
        selected = nil
        check(Move(from: pending.from, to: pending.to, promotion: type), puzzle: puzzle)
    }

    private func check(_ move: Move, puzzle: Puzzle) {
        guard solutionIndex < puzzle.solution.count else { return }
        let expected = puzzle.solution[solutionIndex]
        let isCorrect = move.uci == expected
            || (move.promotion == nil && expected.hasPrefix(move.uci) && expected.count == 5)

        if isCorrect {
            let applied = Move(from: move.from, to: move.to,
                               promotion: expected.count == 5 ? (Move.fromUCI(expected)?.promotion ?? .queen) : move.promotion)
            state = state.applying(applied)
            solutionIndex += 1

            if solutionIndex >= puzzle.solution.count {
                finish(puzzle: puzzle, correct: true)
            } else {
                // Gegnerantwort aus der Lösung automatisch spielen.
                speech.say("Gut! Der Gegner antwortet. Finde jetzt den nächsten Zug.")
                let replyUCI = puzzle.solution[solutionIndex]
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                    if let reply = Move.fromUCI(replyUCI),
                       state.legalMoves().contains(reply) {
                        state = state.applying(reply)
                        solutionIndex += 1
                        if solutionIndex >= puzzle.solution.count {
                            finish(puzzle: puzzle, correct: true)
                        }
                    }
                }
            }
        } else {
            attempts += 1
            if attempts == 1 {
                // Chance sich zu verbessern: Hinweis + nochmal versuchen.
                usedHint = true
                speech.say("Nicht der beste Zug. Hier ist ein Hinweis: \(puzzle.hint) Versuch es noch einmal. Du schaffst das.")
            } else {
                giveUp(puzzle)
            }
        }
    }

    private func giveUp(_ puzzle: Puzzle) {
        guard !finished else { return }
        showSolutionMoves = true
        // Lösung am Brett vormachen.
        var demo = GameState(fen: puzzle.fen) ?? .initial
        for uci in puzzle.solution {
            if let move = Move.fromUCI(uci), demo.legalMoves().contains(move) {
                demo = demo.applying(move)
            }
        }
        state = demo
        solutionIndex = puzzle.solution.count
        finish(puzzle: puzzle, correct: false)
    }

    private func finish(puzzle: Puzzle, correct: Bool) {
        finished = true
        wasCorrect = correct
        sessionTotal += 1
        if correct { sessionSolved += 1 }
        ratingDelta = progress.recordPuzzleResult(puzzle: puzzle, correct: correct, usedHint: usedHint)
        if correct {
            speech.say("Richtig! \(puzzle.explanation)")
        } else {
            speech.say("Die Lösung siehst du jetzt auf dem Brett. \(puzzle.explanation) Dieses Rätsel kommt später wieder, bis du es kannst.")
        }
    }
}
