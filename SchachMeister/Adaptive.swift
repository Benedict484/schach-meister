import Foundation

/// Die Lernbereiche der App. Die App merkt sich pro Bereich,
/// was gut läuft und was noch geübt werden muss.
enum Areas {
    static let tactic = "Taktik"
    static let mate = "Mattmuster"
    static let opening = "Eröffnung"
    static let endgame = "Endspiel"
    static let defense = "Verteidigung"
    static let analysis = "Partien & Analyse"
    static let basics = "Grundlagen & Fehler vermeiden"

    static let all: [String] = [tactic, mate, opening, endgame, defense, analysis, basics]

    static func area(forPuzzleCategory category: String) -> String {
        switch category {
        case "Matt in 1", "Matt in 2":
            return mate
        case "Endspiel":
            return endgame
        case "Verteidigung":
            return defense
        case "Eröffnungsfalle":
            return opening
        case "Deine Fehler":
            return analysis
        default:
            return tactic
        }
    }

    static func area(forLessonChapter chapter: String) -> String {
        switch chapter {
        case "Mattmuster":
            return mate
        case "Eröffnung":
            return opening
        case "Endspiel":
            return endgame
        case "Verteidigung":
            return defense
        case "Taktiken", "Rechnen":
            return tactic
        case "Mittelspiel", "Turnier & Kopf", "Meister-Weg":
            return analysis
        default:
            return basics
        }
    }

    static func chapters(forArea area: String) -> [String] {
        switch area {
        case mate: return ["Mattmuster"]
        case opening: return ["Eröffnung"]
        case endgame: return ["Endspiel"]
        case defense: return ["Verteidigung"]
        case tactic: return ["Taktiken", "Rechnen"]
        case analysis: return ["Mittelspiel", "Turnier & Kopf", "Meister-Weg"]
        default: return ["Grundlagen", "Fehler vermeiden"]
        }
    }

    static func puzzleCategories(forArea area: String) -> [String] {
        switch area {
        case mate: return ["Matt in 1", "Matt in 2"]
        case opening: return ["Eröffnungsfalle"]
        case endgame: return ["Endspiel"]
        case defense: return ["Verteidigung"]
        case analysis: return ["Deine Fehler", "Figur gewinnen"]
        case basics: return ["Figur gewinnen", "Matt in 1"]
        default: return ["Gabel", "Spieß", "Fesselung", "Abzug", "Abzugsschach", "Figur gewinnen"]
        }
    }

    static func symbol(forArea area: String) -> String {
        switch area {
        case tactic: return "⚔️"
        case mate: return "👑"
        case opening: return "🌱"
        case endgame: return "🏁"
        case defense: return "🛡️"
        case analysis: return "🔍"
        default: return "🧱"
        }
    }

    static func simpleText(forArea area: String) -> String {
        switch area {
        case tactic:
            return "Gabel, Spieß, Fesselung und Abzug erkennen. Das gewinnt Figuren."
        case mate:
            return "Mattbilder sofort sehen: Grundreihe, Dame, Turm, Treppe."
        case opening:
            return "Zentrum besetzen, Figuren entwickeln, rochieren. Fallen kennen."
        case endgame:
            return "König aktiv, Freibauern schieben, sicher mattsetzen."
        case defense:
            return "Angriffe abwehren, Matt verhindern, ruhig bleiben."
        case analysis:
            return "Partien spielen, danach die wichtigsten Fehler anschauen und daraus lernen."
        default:
            return "Keine Figuren verschenken. Blunder-Check vor jedem Zug."
        }
    }
}

/// Alle Rätsel der App: alte 122 + neue Bank + eigene Fehler aus Partien.
enum PuzzlePool {
    static var all: [Puzzle] {
        PuzzleData.all + PuzzleBank.all
    }

    static func customPuzzles(progress: ProgressStore) -> [Puzzle] {
        progress.data.customPuzzles.map { custom in
            Puzzle(id: custom.id, fen: custom.fen, solution: [custom.solution],
                   category: "Deine Fehler", title: "Aus deiner Partie",
                   hint: "Diese Stellung kam in deiner Partie vor. Finde den besseren Zug.",
                   explanation: custom.explanation, rating: progress.data.puzzleRating)
        }
    }

    /// Wählt das nächste Rätsel adaptiv:
    /// 1. Fällige Wiederholungen zuerst (falsch gelöst kommt wieder).
    /// 2. Schwache Bereiche kommen öfter, starke seltener.
    /// 3. Schwierigkeit passt zur Rätsel-Wertung.
    /// 4. Noch nie gesehene Rätsel werden bevorzugt.
    static func next(progress: ProgressStore, excludeIDs: Set<String>) -> Puzzle {
        let pool = customPuzzles(progress: progress) + all
        let available = pool.filter { !excludeIDs.contains($0.id) }
        let candidates = available.isEmpty ? pool : available

        // Fällige Wiederholungen haben Vorrang.
        let due = candidates.filter { progress.duePuzzleIDs.contains($0.id) }
        if let pick = due.randomElement(), Bool.random() || due.count >= 3 {
            return pick
        }

        let rating = progress.data.puzzleRating
        func weight(_ puzzle: Puzzle) -> Double {
            let area = Areas.area(forPuzzleCategory: puzzle.category)
            let weakness = 1.15 - progress.areaScore(area)      // schwach = mehr Gewicht
            let distance = abs(Double(puzzle.rating - rating))
            let ratingFit = max(0.15, 1.0 - distance / 700.0)    // nah an der Wertung
            let seen = progress.data.puzzleRecords[puzzle.id] != nil
            let novelty = seen ? 0.35 : 1.0
            let customBonus = puzzle.category == "Deine Fehler" ? 2.2 : 1.0
            return weakness * ratingFit * novelty * customBonus
        }

        // Gewichtete Zufallsauswahl aus den besten Kandidaten.
        let scored = candidates
            .map { (puzzle: $0, weight: weight($0)) }
            .sorted { $0.weight > $1.weight }
        let top = Array(scored.prefix(40))
        let total = top.reduce(0.0) { $0 + $1.weight }
        var roll = Double.random(in: 0..<max(total, 0.001))
        for entry in top {
            roll -= entry.weight
            if roll <= 0 { return entry.puzzle }
        }
        return top.first?.puzzle ?? candidates[0]
    }
}

struct StrategyStep: Identifiable {
    var id: String { title }
    var title: String
    var text: String
}

struct DailyTask: Identifiable {
    var id: String
    var title: String
    var detail: String
}

/// Die Lernstrategie der App, einfach erklärt.
enum LearningStrategy {
    static let headline = "So wirst du Schritt für Schritt besser"
    static let steps: [StrategyStep] = [
        StrategyStep(title: "1. Taktik jeden Tag", text:
         "Rätsel trainieren dein Auge. Du erkennst Gabeln, Spieße und Mattbilder immer schneller, ohne lange zu rechnen."),
        StrategyStep(title: "2. Partien spielen und analysieren", text: "Spiele gegen Bots, die ein bisschen stärker sind als du. Danach zeigt dir die Analyse deine drei wichtigsten Momente. Aus deinen Fehlern macht die App neue Übungen."),
        StrategyStep(title: "3. Eröffnungsprinzipien", text: "Zentrum besetzen, Figuren entwickeln, früh rochieren. Keine Falle mehr übersehen, immer gut aus der Eröffnung kommen."),
        StrategyStep(title: "4. Endspiele sicher gewinnen", text: "König aktiv, Freibauern schieben, mit Dame und Turm sicher mattsetzen. So verschenkst du keine gewonnene Partie mehr."),
        StrategyStep(title: "5. Fehler vermeiden", text: "Der Blunder-Check vor jedem Zug: Hängt eine Figur? Was antwortet der Gegner? Das allein macht dich sofort besser."),
    ]

    /// Tagesplan, angepasst an die schwächsten Bereiche.
    static func dailyTasks(progress: ProgressStore) -> [DailyTask] {
        let weakest = Areas.all.min { progress.areaScore($0) < progress.areaScore($1) } ?? Areas.tactic
        let second = Areas.all
            .filter { $0 != weakest }
            .min { progress.areaScore($0) < progress.areaScore($1) } ?? Areas.mate
        return [
            DailyTask(id: "v2-raetsel", title: "10 Rätsel lösen", detail: "Knopf drücken, Rätsel kommen der Reihe nach. Schwerpunkt heute: \(weakest)."),
            DailyTask(id: "v2-lernen", title: "1 Lern-Schritt machen", detail: "Die App führt dich durch eine Lektion mit Beispiel am Brett. Bereich: \(second)."),
            DailyTask(id: "v2-partie", title: "1 Partie gegen einen Bot", detail: "Ein Bot, der ein bisschen stärker ist als du. Blunder-Check bei jedem Zug."),
            DailyTask(id: "v2-analyse", title: "Partie analysieren", detail: "Die drei wichtigsten Momente anschauen. Eine Sache merken."),
            DailyTask(id: "v2-wiederholung", title: "Wiederholungen erledigen", detail: "Falsch gelöste Rätsel kommen wieder, bis sie sitzen."),
        ]
    }

    /// Nächste geführte Lektion: schwächster Bereich zuerst,
    /// darin die erste noch nicht fertige Lektion.
    static func nextLesson(progress: ProgressStore) -> Lesson {
        let areasByWeakness = Areas.all.sorted { progress.areaScore($0) < progress.areaScore($1) }
        for area in areasByWeakness {
            let chapters = Areas.chapters(forArea: area)
            if let lesson = LessonData.all.first(where: {
                chapters.contains($0.chapter) && !progress.isLessonDone($0.id)
            }) {
                return lesson
            }
        }
        // Alles fertig: schwächsten Bereich wiederholen.
        let weakest = areasByWeakness.first ?? Areas.tactic
        let chapters = Areas.chapters(forArea: weakest)
        return LessonData.all.first { chapters.contains($0.chapter) } ?? LessonData.all[0]
    }

    /// Beispiel-Rätsel zu einer Lektion (für Vormachen + Nachmachen).
    static func examplePuzzle(for lesson: Lesson, progress: ProgressStore) -> Puzzle {
        let area = Areas.area(forLessonChapter: lesson.chapter)
        let categories = Areas.puzzleCategories(forArea: area)
        let pool = PuzzlePool.all.filter { categories.contains($0.category) }
        let unseen = pool.filter { progress.data.puzzleRecords[$0.id] == nil }
        let sorted = (unseen.isEmpty ? pool : unseen)
            .sorted { abs($0.rating - progress.data.puzzleRating) < abs($1.rating - progress.data.puzzleRating) }
        return sorted.first ?? PuzzlePool.all[0]
    }
}
