import SwiftUI

struct TrainingView: View {
    @EnvironmentObject var speech: SpeechManager
    @EnvironmentObject var progress: ProgressStore

    var body: some View {
        ScrollView {
                VStack(spacing: 14) {
                    progressCard
                    NavigationLink {
                        AssessmentView()
                    } label: {
                        menuRow(icon: "🎯", title: "Einstufungstest",
                                detail: progress.data.assessmentRating.map { "Deine Wertung: \($0) – \(progress.data.assessmentLevel ?? "")" }
                                    ?? "Fragen und Stellungen: Wie gut bist du schon?")
                    }
                    NavigationLink {
                        PuzzleListView()
                    } label: {
                        menuRow(icon: "🧩", title: "Rätsel-Training",
                                detail: "\(PuzzlePool.all.count) Rätsel: Matt, Gabel, Spieß, Fesselung und mehr. Gelöst: \(progress.solvedPuzzleCount)")
                    }
                    NavigationLink {
                        PlanView()
                    } label: {
                        menuRow(icon: "📅", title: "Tag-1-Plan & Tagesplan",
                                detail: "In einem Tag direkt besser werden – Mission für Mission abhaken.")
                    }
                    SpeechBar()
                }
                .padding()
            }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Training")
    }

    private var progressCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Level \(progress.level): \(progress.levelName)")
                        .font(.headline).foregroundColor(.white)
                    Spacer()
                    Text("⭐ \(progress.stars)   🔥 \(progress.data.streak) Tage")
                        .foregroundColor(Theme.accent)
                }
                ProgressView(value: Double(progress.xpInLevel), total: 200)
                    .tint(Theme.accent)
                Text("\(progress.data.xp) XP gesamt · \(progress.data.completedLessons.count) von \(LessonData.all.count) Lektionen · \(progress.solvedPuzzleCount) von \(PuzzlePool.all.count) Rätseln · Partien: \(progress.data.gamesWon) Siege aus \(progress.data.gamesPlayed)")
                    .font(.subheadline).foregroundColor(.white.opacity(0.85))
                if !progress.duePuzzleIDs.isEmpty {
                    Text("🔁 \(progress.duePuzzleIDs.count) Rätsel sind heute zur Wiederholung fällig!")
                        .foregroundColor(Theme.accent).font(.subheadline.bold())
                }
            }
        }
    }

    private func menuRow(icon: String, title: String, detail: String) -> some View {
        Card {
            HStack(spacing: 12) {
                Text(icon).font(.system(size: 32))
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.headline).foregroundColor(.white)
                    Text(detail).font(.subheadline).foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.right").foregroundColor(Theme.accent)
            }
        }
    }
}

// MARK: - Rätsel

struct PuzzleListView: View {
    @EnvironmentObject var progress: ProgressStore
    @State private var category = "Alle"

    private var categories: [String] {
        var seen: [String] = []
        for puzzle in PuzzlePool.all where !seen.contains(puzzle.category) {
            seen.append(puzzle.category)
        }
        return seen
    }

    private var filtered: [Puzzle] {
        if category == "Alle" { return PuzzlePool.all }
        if category == "Wiederholung" {
            return PuzzlePool.all.filter { progress.duePuzzleIDs.contains($0.id) }
        }
        return PuzzlePool.all.filter { $0.category == category }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(["Alle", "Wiederholung"] + categories, id: \.self) { cat in
                            Button(cat) { category = cat }
                                .buttonStyle(.borderedProminent)
                                .tint(category == cat ? Theme.accent : Theme.card)
                                .foregroundColor(category == cat ? .black : .white)
                        }
                    }
                }
                if filtered.isEmpty {
                    Text("Hier ist gerade nichts fällig. Gut gemacht! Löse neue Rätsel in einer anderen Kategorie.")
                        .foregroundColor(.white)
                }
                ForEach(filtered) { puzzle in
                    NavigationLink {
                        PuzzleView(puzzle: puzzle)
                    } label: {
                        Card {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("\(puzzle.category): \(puzzle.title)")
                                        .font(.headline).foregroundColor(.white)
                                    Text("Wertung \(puzzle.rating) · \(puzzle.id)")
                                        .font(.subheadline).foregroundColor(.white.opacity(0.75))
                                }
                                Spacer()
                                if (progress.data.puzzleRecords[puzzle.id]?.solvedCount ?? 0) > 0 {
                                    Text("✅")
                                }
                            }
                        }
                    }
                }
            }
            .padding()
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Rätsel")
    }
}

struct PuzzleView: View {
    @EnvironmentObject var speech: SpeechManager
    @EnvironmentObject var progress: ProgressStore
    var puzzle: Puzzle

    @State private var state: GameState
    @State private var selected: Int? = nil
    @State private var solved = false
    @State private var attempts = 0
    @State private var showSolution = false
    @State private var pendingPromotion: Move? = nil

    init(puzzle: Puzzle) {
        self.puzzle = puzzle
        _state = State(initialValue: GameState(fen: puzzle.fen) ?? .initial)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Text("\(puzzle.category) · Wertung \(puzzle.rating)")
                    .foregroundColor(Theme.accent).font(.headline)
                Text(state.turn == .white ? "Weiß zieht und gewinnt." : "Schwarz zieht und gewinnt.")
                    .foregroundColor(.white)
                BoardView(state: state,
                          orientation: (GameState(fen: puzzle.fen)?.turn) ?? .white,
                          selected: selected,
                          legalTargets: selected.map { state.legalMoves(from: $0).map { $0.to } } ?? [],
                          lastMove: nil,
                          hintMove: showSolution ? Move.fromUCI(puzzle.solution.first ?? "") : nil,
                          showLegalMoves: progress.showLegalMoves) { square in
                    tap(square)
                }
                SpeechBar()
                HStack(spacing: 10) {
                    Button("💡 Tipp") {
                        speech.say("Tipp: " + puzzle.hint)
                    }
                    Button("Lösung zeigen") {
                        showSolution = true
                        speech.say("Die Lösung ist markiert. " + puzzle.explanation)
                    }
                    Button("Neu starten") { reset() }
                }
                .buttonStyle(.bordered)
                .tint(Theme.accent)
                if solved {
                    Text("🎉 Richtig! +15 XP. Das Rätsel kommt später zur Wiederholung wieder.")
                        .foregroundColor(Theme.accent).font(.headline)
                        .multilineTextAlignment(.center)
                }
            }
            .padding()
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle(puzzle.title)
        .onAppear {
            speech.say("\(puzzle.title). \(state.turn == .white ? "Weiß" : "Schwarz") zieht. Finde den besten Zug!")
        }
        .confirmationDialog("Bauer verwandeln in:", isPresented: promotionBinding, titleVisibility: .visible) {
            Button("Dame ♛") { choosePromotion(.queen) }
            Button("Turm ♜") { choosePromotion(.rook) }
            Button("Läufer ♝") { choosePromotion(.bishop) }
            Button("Springer ♞") { choosePromotion(.knight) }
            Button("Abbrechen", role: .cancel) { pendingPromotion = nil }
        }
    }

    private var promotionBinding: Binding<Bool> {
        Binding(get: { pendingPromotion != nil },
                set: { if !$0 { pendingPromotion = nil } })
    }

    private func reset() {
        state = GameState(fen: puzzle.fen) ?? .initial
        selected = nil
        solved = false
        attempts = 0
        showSolution = false
    }

    private func tap(_ square: Int) {
        guard !solved else { return }
        if let from = selected {
            let candidates = state.legalMoves(from: from).filter { $0.to == square }
            if candidates.count > 1 {
                pendingPromotion = candidates.first
                return
            }
            if let move = candidates.first {
                check(move)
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
        guard let pending = pendingPromotion else { return }
        pendingPromotion = nil
        check(Move(from: pending.from, to: pending.to, promotion: type))
    }

    private func check(_ move: Move) {
        attempts += 1
        if puzzle.solution.contains(move.uci) {
            let san = state.san(for: move)
            state = state.applying(move)
            selected = nil
            solved = true
            progress.recordPuzzle(id: puzzle.id, correct: true)
            speech.say("Richtig! \(san). \(puzzle.explanation)")
        } else {
            selected = nil
            progress.recordPuzzle(id: puzzle.id, correct: false)
            if attempts >= 2 {
                speech.say("Nicht ganz. Tipp: \(puzzle.hint) Das Rätsel kommt morgen zur Wiederholung wieder.")
            } else {
                speech.say("Das ist nicht der beste Zug. Schau noch einmal genau hin. Suche nach Schach, Schlagen und Drohungen.")
            }
        }
    }
}

// MARK: - Pläne

struct PlanView: View {
    @EnvironmentObject var speech: SpeechManager
    @EnvironmentObject var progress: ProgressStore

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Card {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("🚀 Tag-1-Plan: In einem Tag direkt besser")
                            .font(.headline).foregroundColor(.white)
                        Text("Arbeite die Missionen der Reihe nach ab. Jede Mission bringt XP. Am Ende des Tages siehst du Matt in 1, kennst die Gabel und verschenkst keine Figuren mehr.")
                            .foregroundColor(.white.opacity(0.85)).font(.subheadline)
                        ProgressView(value: Double(progress.data.day1Done.count),
                                     total: Double(PlanData.day1.count))
                            .tint(Theme.accent)
                        Text("\(progress.data.day1Done.count) von \(PlanData.day1.count) Missionen geschafft")
                            .foregroundColor(Theme.accent).font(.subheadline.bold())
                    }
                }
                ForEach(PlanData.day1) { mission in
                    missionRow(mission, done: progress.data.day1Done.contains(mission.id)) {
                        progress.toggleDay1(mission.id)
                    }
                }
                Card {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("📅 Tagesplan (jeden Tag, ca. 30 Minuten)")
                            .font(.headline).foregroundColor(.white)
                        Text("Jeden Tag ein bisschen schlägt einmal viel. Hake ab, was du heute geschafft hast.")
                            .foregroundColor(.white.opacity(0.85)).font(.subheadline)
                    }
                }
                ForEach(PlanData.daily) { mission in
                    missionRow(mission, done: progress.isDailyDone(mission.id)) {
                        progress.toggleDaily(mission.id)
                    }
                }
                SpeechBar()
            }
            .padding()
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Dein Plan")
    }

    private func missionRow(_ mission: Mission, done: Bool, action: @escaping () -> Void) -> some View {
        Card {
            HStack(alignment: .top, spacing: 12) {
                Button {
                    action()
                    if !done {
                        speech.say("Mission geschafft: \(mission.title). Weiter so!")
                    }
                } label: {
                    Image(systemName: done ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 28))
                        .foregroundColor(done ? .green : Theme.accent)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(mission.title)
                        .font(.headline)
                        .foregroundColor(done ? .white.opacity(0.6) : .white)
                        .strikethrough(done)
                    Text(mission.detail)
                        .font(.subheadline).foregroundColor(.white.opacity(0.8))
                }
                Spacer()
            }
        }
    }
}

// MARK: - Einstufungstest

struct AssessmentView: View {
    @EnvironmentObject var speech: SpeechManager
    @EnvironmentObject var progress: ProgressStore

    @State private var step = 0            // 0..<questions, dann boardTasks, dann Ergebnis
    @State private var score = 0
    @State private var answered: Int? = nil
    @State private var boardState: GameState = .initial
    @State private var selected: Int? = nil
    @State private var boardAnswered = false
    @State private var finished = false
    @State private var areaResults: [String: (correct: Int, total: Int)] = [:]

    private func recordArea(_ area: String, correct: Bool) {
        var entry = areaResults[area] ?? (correct: 0, total: 0)
        entry.total += 1
        if correct { entry.correct += 1 }
        areaResults[area] = entry
    }

    private func areaForQuestion(_ index: Int) -> String {
        switch index {
        case 2: return Areas.opening
        case 4: return Areas.tactic
        case 5, 0, 1, 6: return Areas.basics
        case 7: return Areas.analysis
        case 8, 9, 11: return Areas.endgame
        case 10: return Areas.mate
        default: return Areas.basics
        }
    }

    private func areaForBoardTask(_ index: Int) -> String {
        switch index {
        case 0, 1, 2: return Areas.mate
        case 3, 4: return Areas.tactic
        default: return Areas.basics
        }
    }

    private var totalSteps: Int { AssessmentData.questions.count + AssessmentData.boardTasks.count }
    private var maxScore: Int {
        AssessmentData.questions.reduce(0) { $0 + $1.points }
            + AssessmentData.boardTasks.reduce(0) { $0 + $1.points }
    }
    private var rating: Int { 400 + Int(Double(score) / Double(maxScore) * 1600) }
    private var levelText: String {
        switch rating {
        case ..<700: return "Anfänger"
        case ..<1000: return "Fortgeschrittener Anfänger"
        case ..<1300: return "Vereinsspieler-Niveau"
        case ..<1600: return "Starker Spieler"
        default: return "Meister-Niveau"
        }
    }
    private var planText: String {
        switch rating {
        case ..<700:
            return "Dein Plan: Grundlagen-Kapitel lesen, Matt-in-1-Rätsel lösen, gegen Pip und Luna spielen. Wichtigster Trick: der Blunder-Check vor jedem Zug."
        case ..<1000:
            return "Dein Plan: Taktik-Kapitel (Gabel, Spieß, Fesselung), eine Eröffnung lernen, gegen Finn spielen. Jeden Tag zehn Rätsel."
        case ..<1300:
            return "Dein Plan: Mittelspiel-Pläne, Endspiele mit Türmen, Partien nachbesprechen. Spiele gegen Mara und Theo."
        case ..<1600:
            return "Dein Plan: Rechnen vertiefen, Verteidigung und Gegenangriff, Eröffnungen zehn Züge tief lernen. Spiele gegen Vera."
        default:
            return "Dein Plan: Schwere Rätsel, tiefe Endspiele, gegen KAIZER und die Legende kämpfen. Du bist auf dem Meister-Weg."
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if finished {
                    resultCard
                } else if step < AssessmentData.questions.count {
                    questionCard(AssessmentData.questions[step])
                } else {
                    boardCard(AssessmentData.boardTasks[step - AssessmentData.questions.count])
                }
                SpeechBar()
            }
            .padding()
        }
        .background(Theme.background.ignoresSafeArea())
        .navigationTitle("Einstufungstest")
        .onAppear {
            if step == 0 && !finished {
                speech.say("Einstufungstest. Beantworte die Fragen ehrlich. Danach kommen Stellungen auf dem Brett. Am Ende kennst du deine Wertung und deinen persönlichen Plan.")
            }
        }
    }

    private func questionCard(_ q: AssessmentQuestion) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Text("Frage \(step + 1) von \(totalSteps)")
                    .foregroundColor(Theme.accent).font(.subheadline.bold())
                ProgressView(value: Double(step), total: Double(totalSteps)).tint(Theme.accent)
                Text(q.question).font(.title3.bold()).foregroundColor(.white)
                ForEach(Array(q.options.enumerated()), id: \.offset) { index, option in
                    Button {
                        guard answered == nil else { return }
                        answered = index
                        recordArea(areaForQuestion(step), correct: index == q.correctIndex)
                        if index == q.correctIndex {
                            score += q.points
                            speech.say("Richtig! \(q.explanation)")
                        } else {
                            speech.say("Nicht ganz. \(q.explanation)")
                        }
                    } label: {
                        HStack {
                            Text(option).multilineTextAlignment(.leading)
                            Spacer()
                            if let answered {
                                if index == q.correctIndex {
                                    Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
                                } else if index == answered {
                                    Image(systemName: "xmark.circle.fill").foregroundColor(.red)
                                }
                            }
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.white.opacity(0.08))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .foregroundColor(.white)
                    }
                }
                if answered != nil {
                    Button("Weiter") { next() }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.accent)
                        .foregroundColor(.black)
                }
            }
        }
    }

    private func boardCard(_ task: AssessmentBoardTask) -> some View {
        VStack(spacing: 12) {
            Card {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Stellung \(step + 1) von \(totalSteps)")
                        .foregroundColor(Theme.accent).font(.subheadline.bold())
                    ProgressView(value: Double(step), total: Double(totalSteps)).tint(Theme.accent)
                    Text(task.question).foregroundColor(.white)
                    Text(boardState.turn == .white ? "Weiß zieht." : "Schwarz zieht.")
                        .foregroundColor(Theme.accent).font(.headline)
                }
            }
            BoardView(state: boardState,
                      orientation: (GameState(fen: task.fen)?.turn) ?? .white,
                      selected: selected,
                      legalTargets: selected.map { boardState.legalMoves(from: $0).map { $0.to } } ?? [],
                      showLegalMoves: progress.showLegalMoves) { square in
                tapBoard(square, task: task)
            }
            if boardAnswered {
                Button("Weiter") { next() }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accent)
                    .foregroundColor(.black)
            }
        }
        .onAppear {
            boardState = GameState(fen: task.fen) ?? .initial
            selected = nil
            boardAnswered = false
        }
    }

    private func tapBoard(_ square: Int, task: AssessmentBoardTask) {
        guard !boardAnswered else { return }
        if let from = selected {
            let candidates = boardState.legalMoves(from: from).filter { $0.to == square }
            if let move = candidates.first {
                boardAnswered = true
                recordArea(areaForBoardTask(step - AssessmentData.questions.count),
                           correct: move.uci == task.solution
                               || (move.promotion == nil && task.solution.hasPrefix(move.uci)))
                if move.uci == task.solution
                    || (move.promotion == nil && task.solution.hasPrefix(move.uci)) {
                    score += task.points
                    boardState = boardState.applying(
                        Move(from: move.from, to: move.to,
                             promotion: task.solution.count == 5 ? .queen : move.promotion))
                    speech.say("Richtig! \(task.explanation)")
                } else {
                    speech.say("Nicht der beste Zug. \(task.explanation)")
                }
                selected = nil
                return
            }
        }
        if let piece = boardState.board[square], piece.color == boardState.turn {
            selected = square
        } else {
            selected = nil
        }
    }

    private func next() {
        answered = nil
        boardAnswered = false
        selected = nil
        step += 1
        if step >= totalSteps {
            finished = true
            progress.saveAssessment(rating: rating, level: levelText)
            var areas: [String: Int] = [:]
            for (area, entry) in areaResults where entry.total > 0 {
                areas[area] = Int(Double(entry.correct) / Double(entry.total) * 100)
            }
            // Bereiche ohne Testfragen starten neutral in der Mitte.
            for area in Areas.all where areas[area] == nil {
                areas[area] = 50
            }
            progress.saveAssessmentAreas(areas, rating: rating)
            speech.say("Test fertig! Deine geschätzte Wertung ist \(rating). Dein Level: \(levelText). \(planText)")
        }
    }

    private var resultCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Text("🎉 Dein Ergebnis").font(.title2.bold()).foregroundColor(.white)
                Text("Geschätzte Wertung: \(rating)")
                    .font(.title.bold()).foregroundColor(Theme.accent)
                Text("Level: \(levelText)").font(.headline).foregroundColor(.white)
                Text(planText).foregroundColor(.white.opacity(0.9))
                ForEach(Areas.all, id: \.self) { area in
                    HStack {
                        Text("\(Areas.symbol(forArea: area)) \(area)")
                            .foregroundColor(.white).font(.subheadline)
                        Spacer()
                        Text(progress.areaLabel(area))
                            .foregroundColor(Theme.accent).font(.subheadline.bold())
                    }
                }
                Text("Dein Lernplan und die Rätsel passen sich jetzt an diese Bereiche an. Schwache Bereiche kommen öfter, bis sie stark sind.")
                    .foregroundColor(.white.opacity(0.85)).font(.subheadline)
                Text("Starte jetzt mit dem Tag-1-Plan. In einem Tag wirst du direkt besser: keine Figuren verschenken, Matt in 1 sehen, Gabeln erkennen.")
                    .foregroundColor(.white.opacity(0.9))
                Button("Test noch einmal machen") {
                    step = 0
                    score = 0
                    finished = false
                    answered = nil
                    areaResults = [:]
                }
                .buttonStyle(.bordered)
                .tint(Theme.accent)
            }
        }
    }
}
