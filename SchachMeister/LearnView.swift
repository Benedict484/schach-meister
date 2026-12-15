import SwiftUI

/// Lern-Bereich: Ein großer Knopf, die App führt Schritt für Schritt.
/// Erst Einschätzung, dann persönlicher Plan, dann geführte Lektionen
/// mit Beispiel am Brett: vormachen, nachmachen, bei Fehler Hinweis.
struct LearnView: View {
    @EnvironmentObject var speech: SpeechManager
    @EnvironmentObject var progress: ProgressStore

    @State private var sessionActive = false
    @State private var lesson: Lesson? = nil
    @State private var example: Puzzle? = nil
    @State private var phase = 0          // 0 Lektion, 1 Beispiel zeigen, 2 selbst machen, 3 fertig
    @State private var boardState: GameState = .initial
    @State private var selected: Int? = nil
    @State private var attempts = 0
    @State private var pendingPromotion: Move? = nil

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if sessionActive, let lesson {
                        lessonSession(lesson)
                    } else {
                        overview
                    }
                    SpeechBar()
                }
                .padding()
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Lernen")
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

    // MARK: Übersicht

    private var overview: some View {
        VStack(spacing: 14) {
            Card {
                VStack(spacing: 14) {
                    Text("🎓 Lernen")
                        .font(.largeTitle.bold()).foregroundColor(.white)
                    if progress.data.assessmentRating == nil {
                        Text("Zuerst beantwortest du ein paar Fragen und löst Stellungen. So schätzt die App ein, wie gut du bist und wo deine Stärken und Schwächen sind. Danach bekommst du deinen persönlichen Lernplan.")
                            .foregroundColor(.white.opacity(0.9))
                            .multilineTextAlignment(.center)
                        NavigationLink {
                            AssessmentView()
                        } label: {
                            Text("▶️ Einschätzung starten")
                                .font(.title3.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.accent)
                        .foregroundColor(.black)
                    } else {
                        Text("Deine Einschätzung: \(progress.data.assessmentRating ?? 0) (\(progress.data.assessmentLevel ?? "")). Die Stimme bringt dir alles bei, mit Beispielen am Brett. Du musst nichts aussuchen: Knopf drücken, die App führt dich.")
                            .foregroundColor(.white.opacity(0.9))
                            .multilineTextAlignment(.center)
                        Button {
                            startSession()
                        } label: {
                            Text("▶️ Lernen starten")
                                .font(.title3.bold())
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.accent)
                        .foregroundColor(.black)
                        NavigationLink("Einschätzung noch einmal machen") {
                            AssessmentView()
                        }
                        .foregroundColor(Theme.accent)
                    }
                }
            }

            strengthsCard
            dailyPlanCard
            strategyCard

            Card {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Mehr zum Stöbern").font(.headline).foregroundColor(.white)
                    NavigationLink("📚 Alle \(LessonData.all.count) Lektionen") {
                        LessonsView()
                    }
                    .foregroundColor(Theme.accent)
                    NavigationLink("🎯 Training und Tag-1-Plan") {
                        TrainingView()
                    }
                    .foregroundColor(Theme.accent)
                    if !progress.data.lastGameMovesUCI.isEmpty {
                        NavigationLink("🔍 Letzte Partie analysieren (\(progress.data.lastGameBotName))") {
                            AnalysisView(movesUCI: progress.data.lastGameMovesUCI,
                                         playerColor: PieceColor(rawValue: progress.data.lastGamePlayerColor) ?? .white)
                        }
                        .foregroundColor(Theme.accent)
                    }
                }
            }
        }
    }

    private var strengthsCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Deine Stärken und Schwächen").font(.headline).foregroundColor(.white)
                ForEach(Areas.all, id: \.self) { area in
                    HStack(spacing: 8) {
                        Text(Areas.symbol(forArea: area))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(area).foregroundColor(.white).font(.subheadline.bold())
                            Text(Areas.simpleText(forArea: area))
                                .foregroundColor(.white.opacity(0.65)).font(.caption)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            ProgressView(value: progress.areaScore(area))
                                .tint(Theme.accent)
                                .frame(width: 80)
                            Text(progress.areaLabel(area))
                                .font(.caption.bold()).foregroundColor(Theme.accent)
                        }
                    }
                }
                Text("Die App passt Lektionen, Rätsel und Tagesplan an diese Werte an. Schwache Bereiche kommen öfter, bis sie stark sind.")
                    .font(.caption).foregroundColor(.white.opacity(0.7))
            }
        }
    }

    private var dailyPlanCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("📅 Dein Tagesplan").font(.headline).foregroundColor(.white)
                ForEach(LearningStrategy.dailyTasks(progress: progress), id: \.id) { task in
                    Button {
                        progress.toggleDaily(task.id)
                    } label: {
                        HStack(alignment: .top, spacing: 10) {
                            Image(systemName: progress.isDailyDone(task.id)
                                  ? "checkmark.circle.fill" : "circle")
                                .foregroundColor(progress.isDailyDone(task.id) ? .green : .white.opacity(0.5))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(task.title)
                                    .foregroundColor(.white).font(.subheadline.bold())
                                    .strikethrough(progress.isDailyDone(task.id))
                                Text(task.detail)
                                    .foregroundColor(.white.opacity(0.7)).font(.caption)
                                    .multilineTextAlignment(.leading)
                            }
                            Spacer()
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var strategyCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("🧭 \(LearningStrategy.headline)")
                    .font(.headline).foregroundColor(.white)
                ForEach(LearningStrategy.steps, id: \.title) { step in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(step.title).foregroundColor(Theme.accent).font(.subheadline.bold())
                        Text(step.text).foregroundColor(.white.opacity(0.88)).font(.subheadline)
                    }
                }
                Button("🔊 Strategie vorlesen") {
                    speech.speakNow(LearningStrategy.headline + ". "
                        + LearningStrategy.steps.map { $0.title + ". " + $0.text }.joined(separator: " "))
                }
                .buttonStyle(.bordered)
                .tint(Theme.accent)
            }
        }
    }

    // MARK: Geführte Lektion

    private func lessonSession(_ lesson: Lesson) -> some View {
        VStack(spacing: 12) {
            Card {
                VStack(alignment: .leading, spacing: 8) {
                    Text("\(lesson.chapter) · \(Areas.area(forLessonChapter: lesson.chapter))")
                        .font(.subheadline.bold()).foregroundColor(Theme.accent)
                    Text(lesson.title).font(.title3.bold()).foregroundColor(.white)
                    if phase == 0 {
                        Text(lesson.body).foregroundColor(.white.opacity(0.92))
                        Text("⭐ Merksatz: \(lesson.keyPoint)")
                            .foregroundColor(Theme.accent).font(.headline)
                    } else if phase == 1 {
                        Text("Schau dir das Beispiel am Brett an. Ich mache den Zug vor.")
                            .foregroundColor(.white.opacity(0.92))
                    } else if phase == 2 {
                        Text("Jetzt du: Finde den besten Zug selbst. \(example?.title ?? "")")
                            .foregroundColor(.white.opacity(0.92))
                    } else {
                        Text("✅ Geschafft! \(example?.explanation ?? lesson.keyPoint)")
                            .foregroundColor(.white.opacity(0.92))
                    }
                }
            }

            if phase >= 1, let example {
                BoardView(state: boardState,
                          orientation: (GameState(fen: example.fen)?.turn) ?? .white,
                          selected: selected,
                          legalTargets: selected.map { boardState.legalMoves(from: $0).map { $0.to } } ?? [],
                          hintMove: phase == 1 ? Move.fromUCI(example.solution.first ?? "") : nil,
                          showLegalMoves: progress.showLegalMoves) { square in
                    if phase == 2 { tap(square) }
                }
            }

            sessionButtons(lesson)
        }
    }

    @ViewBuilder
    private func sessionButtons(_ currentLesson: Lesson) -> some View {
        if phase == 0 {
            VStack(spacing: 10) {
                Button("🔊 Lektion vorlesen") {
                    speech.speakNow("\(currentLesson.title). \(currentLesson.body) Merksatz: \(currentLesson.keyPoint)")
                }
                .buttonStyle(.bordered).tint(Theme.accent)
                Button {
                    phase = 1
                    showExample()
                } label: {
                    Text("▶️ Beispiel am Brett zeigen")
                        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent).tint(Theme.accent).foregroundColor(.black)
            }
        } else if phase == 1 {
            Button {
                resetExampleForTask()
                phase = 2
                speech.say("Jetzt du. Finde den besten Zug selbst. \(example?.hint ?? "")")
            } label: {
                Text("▶️ Jetzt selbst machen")
                    .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent).tint(Theme.accent).foregroundColor(.black)
        } else if phase == 2 {
            Button("💡 Hinweis") {
                speech.say(example?.hint ?? "Schau nach Schachzügen, Schlagzügen und Drohungen.")
            }
            .buttonStyle(.bordered).tint(Theme.accent)
        } else {
            VStack(spacing: 10) {
                Button {
                    startSession()
                } label: {
                    Text("▶️ Nächster Lern-Schritt")
                        .font(.headline).frame(maxWidth: .infinity).padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent).tint(Theme.accent).foregroundColor(.black)
                Button("Für heute genug") {
                    sessionActive = false
                    lesson = nil
                }
                .buttonStyle(.bordered).tint(Theme.accent)
            }
        }
    }

    // MARK: Logik

    private func startSession() {
        let next = LearningStrategy.nextLesson(progress: progress)
        lesson = next
        example = LearningStrategy.examplePuzzle(for: next, progress: progress)
        phase = 0
        attempts = 0
        selected = nil
        sessionActive = true
        speech.say("\(next.title). \(next.body) Merksatz: \(next.keyPoint)")
    }

    private func showExample() {
        guard let example else { return }
        var demo = GameState(fen: example.fen) ?? .initial
        boardState = demo
        speech.say("Beispiel: \(example.title) \(example.hint)")
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            for uci in example.solution {
                if let move = Move.fromUCI(uci), demo.legalMoves().contains(move) {
                    demo = demo.applying(move)
                }
            }
            boardState = demo
            speech.say("So geht es: \(example.explanation)")
        }
    }

    private func resetExampleForTask() {
        guard let example else { return }
        boardState = GameState(fen: example.fen) ?? .initial
        selected = nil
        attempts = 0
    }

    private func tap(_ square: Int) {
        guard phase == 2, let example else { return }
        if let from = selected {
            let candidates = boardState.legalMoves(from: from).filter { $0.to == square }
            if candidates.count > 1 {
                pendingPromotion = candidates[0]
                return
            }
            if let move = candidates.first {
                check(move, example: example)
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

    private func choosePromotion(_ type: PieceType) {
        guard let pending = pendingPromotion, let example else { return }
        pendingPromotion = nil
        selected = nil
        check(Move(from: pending.from, to: pending.to, promotion: type), example: example)
    }

    private func check(_ move: Move, example: Puzzle) {
        guard let expected = example.solution.first else { return }
        let isCorrect = move.uci == expected
            || (move.promotion == nil && expected.hasPrefix(move.uci) && expected.count == 5)
        if isCorrect {
            let applied = Move(from: move.from, to: move.to,
                               promotion: expected.count == 5 ? (Move.fromUCI(expected)?.promotion ?? .queen) : move.promotion)
            boardState = boardState.applying(applied)
            completeSession(correct: true)
        } else {
            attempts += 1
            if attempts == 1 {
                speech.say("Nicht ganz. Hinweis: \(example.hint) Versuch es noch einmal.")
            } else {
                // Lösung zeigen und erklären, dann weiter.
                var demo = GameState(fen: example.fen) ?? .initial
                for uci in example.solution {
                    if let m = Move.fromUCI(uci), demo.legalMoves().contains(m) {
                        demo = demo.applying(m)
                    }
                }
                boardState = demo
                completeSession(correct: false)
            }
        }
    }

    private func completeSession(correct: Bool) {
        guard let lesson else { return }
        phase = 3
        progress.completeLesson(lesson.id)
        progress.recordArea(Areas.area(forLessonChapter: lesson.chapter), correct: correct)
        progress.data.learnSessionsDone += 1
        if let example {
            progress.recordPuzzle(id: example.id, correct: correct)
        }
        if correct {
            speech.say("Richtig! \(example?.explanation ?? lesson.keyPoint) Lektion geschafft.")
        } else {
            speech.say("Die Lösung siehst du jetzt auf dem Brett. \(example?.explanation ?? "") Kein Problem: Diese Übung kommt später wieder.")
        }
    }
}
