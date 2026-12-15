import Combine
import Foundation

struct PuzzleRecord: Codable, Equatable {
    var solvedCount = 0
    var wrongCount = 0
    var dueDate: Date? = nil   // wann das Rätsel zur Wiederholung fällig ist
    var intervalDays = 1
}

struct AreaStat: Codable, Equatable {
    var correct = 0
    var wrong = 0
    var last: Date? = nil
    var total: Int { correct + wrong }
    var score: Double { total == 0 ? 0.5 : Double(correct) / Double(total) }
}

struct CustomPuzzle: Codable, Identifiable, Equatable {
    var id: String
    var fen: String
    var solution: String
    var explanation: String
    var created: Date
}

struct ProgressData: Codable {
    var xp = 0
    var completedLessons: [String] = []
    var puzzleRecords: [String: PuzzleRecord] = [:]
    var day1Done: [String] = []
    var assessmentRating: Int? = nil
    var assessmentLevel: String? = nil
    var assessmentDate: Date? = nil
    var streak = 0
    var lastTrainingDay: Date? = nil
    var gamesPlayed = 0
    var gamesWon = 0
    var dailyDone: [String: [String]] = [:]  // Datum -> erledigte Tagesaufgaben
    // v2.0: adaptives Training (neue Keys, alte Daten bleiben lesbar)
    var puzzleRating = 800
    var puzzleStreak = 0
    var puzzleBestStreak = 0
    var puzzlesSolvedTotal = 0
    var puzzlesWrongTotal = 0
    var areaStats: [String: AreaStat] = [:]
    var assessmentAreas: [String: Int] = [:]   // Bereich -> Prozent 0...100
    var customPuzzles: [CustomPuzzle] = []
    var lastGameMovesUCI: [String] = []
    var lastGamePlayerColor = "white"
    var lastGameBotName = ""
    var analysesDone = 0
    var learnSessionsDone = 0


    enum CodingKeys: String, CodingKey {
        case xp
        case completedLessons
        case puzzleRecords
        case day1Done
        case assessmentRating
        case assessmentLevel
        case assessmentDate
        case streak
        case lastTrainingDay
        case gamesPlayed
        case gamesWon
        case dailyDone
        case puzzleRating
        case puzzleStreak
        case puzzleBestStreak
        case puzzlesSolvedTotal
        case puzzlesWrongTotal
        case areaStats
        case assessmentAreas
        case customPuzzles
        case lastGameMovesUCI
        case lastGamePlayerColor
        case lastGameBotName
        case analysesDone
        case learnSessionsDone
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(xp, forKey: .xp)
        try c.encode(completedLessons, forKey: .completedLessons)
        try c.encode(puzzleRecords, forKey: .puzzleRecords)
        try c.encode(day1Done, forKey: .day1Done)
        try c.encode(assessmentRating, forKey: .assessmentRating)
        try c.encode(assessmentLevel, forKey: .assessmentLevel)
        try c.encode(assessmentDate, forKey: .assessmentDate)
        try c.encode(streak, forKey: .streak)
        try c.encode(lastTrainingDay, forKey: .lastTrainingDay)
        try c.encode(gamesPlayed, forKey: .gamesPlayed)
        try c.encode(gamesWon, forKey: .gamesWon)
        try c.encode(dailyDone, forKey: .dailyDone)
        try c.encode(puzzleRating, forKey: .puzzleRating)
        try c.encode(puzzleStreak, forKey: .puzzleStreak)
        try c.encode(puzzleBestStreak, forKey: .puzzleBestStreak)
        try c.encode(puzzlesSolvedTotal, forKey: .puzzlesSolvedTotal)
        try c.encode(puzzlesWrongTotal, forKey: .puzzlesWrongTotal)
        try c.encode(areaStats, forKey: .areaStats)
        try c.encode(assessmentAreas, forKey: .assessmentAreas)
        try c.encode(customPuzzles, forKey: .customPuzzles)
        try c.encode(lastGameMovesUCI, forKey: .lastGameMovesUCI)
        try c.encode(lastGamePlayerColor, forKey: .lastGamePlayerColor)
        try c.encode(lastGameBotName, forKey: .lastGameBotName)
        try c.encode(analysesDone, forKey: .analysesDone)
        try c.encode(learnSessionsDone, forKey: .learnSessionsDone)
    }

    init() {}

    // Eigener Decoder: fehlende neue Keys (alte App-Version) bekommen Standardwerte,
    // damit der vorhandene Fortschritt beim Update erhalten bleibt.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        xp = try c.decodeIfPresent(Int.self, forKey: .xp) ?? 0
        completedLessons = try c.decodeIfPresent([String].self, forKey: .completedLessons) ?? []
        puzzleRecords = try c.decodeIfPresent([String: PuzzleRecord].self, forKey: .puzzleRecords) ?? [:]
        day1Done = try c.decodeIfPresent([String].self, forKey: .day1Done) ?? []
        assessmentRating = try c.decodeIfPresent(Int.self, forKey: .assessmentRating)
        assessmentLevel = try c.decodeIfPresent(String.self, forKey: .assessmentLevel)
        assessmentDate = try c.decodeIfPresent(Date.self, forKey: .assessmentDate)
        streak = try c.decodeIfPresent(Int.self, forKey: .streak) ?? 0
        lastTrainingDay = try c.decodeIfPresent(Date.self, forKey: .lastTrainingDay)
        gamesPlayed = try c.decodeIfPresent(Int.self, forKey: .gamesPlayed) ?? 0
        gamesWon = try c.decodeIfPresent(Int.self, forKey: .gamesWon) ?? 0
        dailyDone = try c.decodeIfPresent([String: [String]].self, forKey: .dailyDone) ?? [:]
        puzzleRating = try c.decodeIfPresent(Int.self, forKey: .puzzleRating) ?? 800
        puzzleStreak = try c.decodeIfPresent(Int.self, forKey: .puzzleStreak) ?? 0
        puzzleBestStreak = try c.decodeIfPresent(Int.self, forKey: .puzzleBestStreak) ?? 0
        puzzlesSolvedTotal = try c.decodeIfPresent(Int.self, forKey: .puzzlesSolvedTotal) ?? 0
        puzzlesWrongTotal = try c.decodeIfPresent(Int.self, forKey: .puzzlesWrongTotal) ?? 0
        areaStats = try c.decodeIfPresent([String: AreaStat].self, forKey: .areaStats) ?? [:]
        assessmentAreas = try c.decodeIfPresent([String: Int].self, forKey: .assessmentAreas) ?? [:]
        customPuzzles = try c.decodeIfPresent([CustomPuzzle].self, forKey: .customPuzzles) ?? []
        lastGameMovesUCI = try c.decodeIfPresent([String].self, forKey: .lastGameMovesUCI) ?? []
        lastGamePlayerColor = try c.decodeIfPresent(String.self, forKey: .lastGamePlayerColor) ?? "white"
        lastGameBotName = try c.decodeIfPresent(String.self, forKey: .lastGameBotName) ?? ""
        analysesDone = try c.decodeIfPresent(Int.self, forKey: .analysesDone) ?? 0
        learnSessionsDone = try c.decodeIfPresent(Int.self, forKey: .learnSessionsDone) ?? 0
    }
}

/// Speichert den ganzen Fortschritt dauerhaft auf dem iPhone (UserDefaults).
final class ProgressStore: ObservableObject {
    @Published var data: ProgressData {
        didSet { save() }
    }
    @Published var showLegalMoves: Bool {
        didSet { UserDefaults.standard.set(showLegalMoves, forKey: "showLegalMoves") }
    }
    @Published var warnOnBlunder: Bool {
        didSet { UserDefaults.standard.set(warnOnBlunder, forKey: "warnOnBlunder") }
    }
    @Published var clockMinutes: Int {
        didSet { UserDefaults.standard.set(clockMinutes, forKey: "clockMinutes") }
    }

    private let key = "schachMeisterProgressV1"

    init() {
        if let raw = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode(ProgressData.self, from: raw) {
            self.data = decoded
        } else {
            self.data = ProgressData()
        }
        self.showLegalMoves = UserDefaults.standard.object(forKey: "showLegalMoves") as? Bool ?? true
        self.warnOnBlunder = UserDefaults.standard.object(forKey: "warnOnBlunder") as? Bool ?? true
        self.clockMinutes = UserDefaults.standard.integer(forKey: "clockMinutes")
    }

    private func save() {
        if let raw = try? JSONEncoder().encode(data) {
            UserDefaults.standard.set(raw, forKey: key)
        }
    }

    // MARK: Level & XP

    var level: Int { data.xp / 200 + 1 }
    var xpInLevel: Int { data.xp % 200 }
    var levelName: String {
        switch level {
        case 1: return "Neuling"
        case 2: return "Entdecker"
        case 3: return "Taktiker"
        case 4: return "Stratege"
        case 5: return "Meister-Schüler"
        case 6: return "Meister"
        case 7: return "Großmeister-Schüler"
        default: return "Legende"
        }
    }
    var stars: Int {
        data.completedLessons.count / 5 + solvedPuzzleCount / 10
    }
    var solvedPuzzleCount: Int {
        data.puzzleRecords.values.filter { $0.solvedCount > 0 }.count
    }

    func addXP(_ amount: Int) {
        data.xp += amount
        touchStreak()
    }

    func touchStreak() {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        if let last = data.lastTrainingDay {
            let lastDay = cal.startOfDay(for: last)
            if lastDay == today {
                // heute schon gezählt
            } else if cal.date(byAdding: .day, value: 1, to: lastDay) == today {
                data.streak += 1
                data.lastTrainingDay = today
            } else {
                data.streak = 1
                data.lastTrainingDay = today
            }
        } else {
            data.streak = 1
            data.lastTrainingDay = today
        }
    }

    // MARK: Lektionen

    func isLessonDone(_ id: String) -> Bool { data.completedLessons.contains(id) }

    func completeLesson(_ id: String) {
        guard !data.completedLessons.contains(id) else { return }
        data.completedLessons.append(id)
        addXP(30)
    }

    // MARK: Rätsel + Wiederholung (Spaced Repetition)

    func recordPuzzle(id: String, correct: Bool) {
        var record = data.puzzleRecords[id] ?? PuzzleRecord()
        if correct {
            record.solvedCount += 1
            // Richtig: Intervall verdoppeln (1, 2, 4, 8 … Tage)
            record.intervalDays = min(record.intervalDays * 2, 30)
            record.dueDate = Calendar.current.date(byAdding: .day, value: record.intervalDays, to: Date())
            data.puzzleRecords[id] = record
            addXP(15)
        } else {
            record.wrongCount += 1
            record.intervalDays = 1
            // Falsch: morgen wiederholen
            record.dueDate = Calendar.current.date(byAdding: .day, value: 1, to: Date())
            data.puzzleRecords[id] = record
            touchStreak()
        }
    }

    /// Rätsel, die heute zur Wiederholung fällig sind.
    var duePuzzleIDs: [String] {
        let now = Date()
        return data.puzzleRecords
            .filter { $0.value.dueDate != nil && $0.value.dueDate! <= now }
            .map { $0.key }
            .sorted()
    }

    // MARK: Tag-1-Plan & Tagesplan

    func toggleDay1(_ id: String) {
        if data.day1Done.contains(id) {
            data.day1Done.removeAll { $0 == id }
        } else {
            data.day1Done.append(id)
            addXP(20)
        }
    }

    var todayKey: String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    func isDailyDone(_ id: String) -> Bool {
        data.dailyDone[todayKey]?.contains(id) ?? false
    }

    func toggleDaily(_ id: String) {
        var list = data.dailyDone[todayKey] ?? []
        if list.contains(id) {
            list.removeAll { $0 == id }
        } else {
            list.append(id)
            data.dailyDone[todayKey] = list
            addXP(15)
            return
        }
        data.dailyDone[todayKey] = list
    }

    func recordGame(won: Bool) {
        data.gamesPlayed += 1
        if won {
            data.gamesWon += 1
            addXP(40)
        } else {
            addXP(10)
        }
    }

    func saveAssessment(rating: Int, level: String) {
        data.assessmentRating = rating
        data.assessmentLevel = level
        data.assessmentDate = Date()
        addXP(50)
    }

    // MARK: v2.0 Adaptiv: Bereiche, Rätsel-Wertung, eigene Fehler

    func recordArea(_ area: String, correct: Bool) {
        var stat = data.areaStats[area] ?? AreaStat()
        if correct { stat.correct += 1 } else { stat.wrong += 1 }
        stat.last = Date()
        data.areaStats[area] = stat
    }

    /// 0...1, wie gut ein Bereich läuft (Einstufung zählt mit, bis echte Daten da sind).
    func areaScore(_ area: String) -> Double {
        if let stat = data.areaStats[area], stat.total >= 3 {
            return stat.score
        }
        if let assessed = data.assessmentAreas[area] {
            let base = Double(assessed) / 100.0
            if let stat = data.areaStats[area], stat.total > 0 {
                return (base + stat.score) / 2
            }
            return base
        }
        return 0.5
    }

    func areaLabel(_ area: String) -> String {
        let score = areaScore(area)
        if score >= 0.75 { return "stark" }
        if score >= 0.55 { return "gut" }
        if score >= 0.4 { return "üben" }
        return "Schwerpunkt"
    }

    /// Rätsel-Ergebnis: Wertung wie bei Chess.com (Elo-artig), Serie, Bereich.
    @discardableResult
    func recordPuzzleResult(puzzle: Puzzle, correct: Bool, usedHint: Bool) -> Int {
        let expected = 1.0 / (1.0 + pow(10.0, Double(puzzle.rating - data.puzzleRating) / 400.0))
        let result = correct ? (usedHint ? 0.7 : 1.0) : 0.0
        let delta = Int((32.0 * (result - expected)).rounded())
        data.puzzleRating = max(300, min(2600, data.puzzleRating + delta))
        if correct {
            data.puzzleStreak += 1
            data.puzzleBestStreak = max(data.puzzleBestStreak, data.puzzleStreak)
            data.puzzlesSolvedTotal += 1
        } else {
            data.puzzleStreak = 0
            data.puzzlesWrongTotal += 1
        }
        recordArea(Areas.area(forPuzzleCategory: puzzle.category), correct: correct)
        recordPuzzle(id: puzzle.id, correct: correct)
        return delta
    }

    func saveAssessmentAreas(_ areas: [String: Int], rating: Int) {
        data.assessmentAreas = areas
        if data.puzzlesSolvedTotal == 0 {
            data.puzzleRating = max(400, min(1800, rating))
        }
    }

    func addCustomPuzzle(fen: String, solution: String, explanation: String) {
        let id = "F" + String(abs(fen.hashValue) % 100000)
        guard !data.customPuzzles.contains(where: { $0.fen == fen }) else { return }
        data.customPuzzles.insert(
            CustomPuzzle(id: id, fen: fen, solution: solution,
                         explanation: explanation, created: Date()), at: 0)
        if data.customPuzzles.count > 60 {
            data.customPuzzles = Array(data.customPuzzles.prefix(60))
        }
    }

    func saveLastGame(movesUCI: [String], playerColor: PieceColor, botName: String) {
        guard movesUCI.count >= 4 else { return }
        data.lastGameMovesUCI = movesUCI
        data.lastGamePlayerColor = playerColor.rawValue
        data.lastGameBotName = botName
    }
}
