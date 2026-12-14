import Foundation

struct PuzzleRecord: Codable, Equatable {
    var solvedCount = 0
    var wrongCount = 0
    var dueDate: Date? = nil   // wann das Rätsel zur Wiederholung fällig ist
    var intervalDays = 1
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
}
