import Combine
import Foundation
import UIKit

enum PlayMode: String, CaseIterable {
    case bot = "Gegen Bot"
    case localFriend = "Freund am iPhone"
    case codeFriend = "Freund per Code"
}

struct FriendCode: Codable {
    var fen: String
    var movesUCI: [String]
    var sanList: [String]
    var whiteName: String
    var blackName: String
    var note: String

    func encoded() -> String {
        guard let data = try? JSONEncoder().encode(self) else { return "" }
        return "SCHACH1:" + data.base64EncodedString()
    }

    static func decode(_ text: String) -> FriendCode? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let payload = trimmed.hasPrefix("SCHACH1:") ? String(trimmed.dropFirst(8)) : trimmed
        guard let data = Data(base64Encoded: payload),
              let code = try? JSONDecoder().decode(FriendCode.self, from: data) else { return nil }
        return code
    }
}

final class GameViewModel: ObservableObject {
    @Published var state: GameState = .initial
    @Published var selected: Int? = nil
    @Published var orientation: PieceColor = .white
    @Published var mode: PlayMode = .bot
    @Published var playerColor: PieceColor = .white
    @Published var bot: Bot = Bots.all[2]
    @Published var sanList: [String] = []
    @Published var movesUCI: [String] = []
    @Published var statusText: String = "Weiß beginnt. Viel Erfolg!"
    @Published var isBotThinking = false
    @Published var hintMove: Move? = nil
    @Published var pendingPromotion: Move? = nil
    @Published var gameOver = false
    @Published var whiteSeconds: Int? = nil
    @Published var blackSeconds: Int? = nil
    @Published var whiteName = "Benedict"
    @Published var blackName = "Bot"
    @Published var exportedCode = ""
    @Published var drawOfferText: String? = nil

    private var history: [GameState] = []
    private var positionCounts: [String: Int] = [:]
    private var timer: Timer? = nil
    private var generation = 0
    private var recordedResult = false

    var lastMove: Move? {
        movesUCI.last.flatMap { Move.fromUCI($0) }
    }

    var legalTargets: [Int] {
        guard let selected else { return [] }
        return state.legalMoves(from: selected).map { $0.to }
    }

    var isPlayerTurn: Bool {
        switch mode {
        case .bot: return state.turn == playerColor && !gameOver
        case .localFriend, .codeFriend: return !gameOver
        }
    }

    func newGame(mode: PlayMode, playerColor: PieceColor, bot: Bot, clockMinutes: Int,
                 whiteName: String, blackName: String, speech: SpeechManager) {
        generation += 1
        self.mode = mode
        self.playerColor = playerColor
        self.bot = bot
        self.whiteName = whiteName
        self.blackName = blackName
        state = .initial
        selected = nil
        hintMove = nil
        sanList = []
        movesUCI = []
        history = []
        positionCounts = [state.positionKey: 1]
        gameOver = false
        recordedResult = false
        drawOfferText = nil
        exportedCode = ""
        orientation = mode == .bot ? playerColor : .white
        if clockMinutes > 0 {
            whiteSeconds = clockMinutes * 60
            blackSeconds = clockMinutes * 60
            startTimer(speech: speech)
        } else {
            whiteSeconds = nil
            blackSeconds = nil
            stopTimer()
        }
        statusText = mode == .bot
            ? "Du spielst \(playerColor.name) gegen \(bot.name) (\(bot.rating))."
            : "Neue Partie. Weiß beginnt."
        speech.say(statusText + " Denke an den Blunder-Check: Hängt eine Figur? Was antwortet der Gegner?")
        maybeBotMove(speech: speech, progress: nil)
    }

    func loadFriendCode(_ code: FriendCode, speech: SpeechManager) -> Bool {
        guard let loaded = GameState(fen: code.fen) else { return false }
        generation += 1
        mode = .codeFriend
        state = loaded
        sanList = code.sanList
        movesUCI = code.movesUCI
        whiteName = code.whiteName
        blackName = code.blackName
        history = []
        positionCounts = [state.positionKey: 1]
        selected = nil
        hintMove = nil
        gameOver = false
        recordedResult = false
        exportedCode = ""
        stopTimer()
        whiteSeconds = nil
        blackSeconds = nil
        orientation = state.turn
        statusText = "\(state.turn.name) ist am Zug. Mache deinen Zug und schicke dann den neuen Code zurück."
        speech.say(statusText)
        return true
    }

    func makeFriendCode(note: String) -> String {
        let code = FriendCode(fen: state.fen, movesUCI: movesUCI, sanList: sanList,
                              whiteName: whiteName, blackName: blackName, note: note)
        exportedCode = code.encoded()
        return exportedCode
    }

    // MARK: Eingabe

    func tap(square: Int, speech: SpeechManager, progress: ProgressStore) {
        guard isPlayerTurn, !isBotThinking else { return }
        if let selectedSquare = selected {
            let candidates = state.legalMoves(from: selectedSquare).filter { $0.to == square }
            if !candidates.isEmpty {
                if candidates.count > 1 {
                    // Umwandlung: Auswahl anzeigen
                    pendingPromotion = candidates.first
                    return
                }
                perform(candidates[0], speech: speech, progress: progress)
                return
            }
        }
        if let piece = state.board[square], piece.color == state.turn {
            selected = square
        } else {
            selected = nil
        }
    }

    func choosePromotion(_ type: PieceType, speech: SpeechManager, progress: ProgressStore) {
        guard let pending = pendingPromotion else { return }
        pendingPromotion = nil
        perform(Move(from: pending.from, to: pending.to, promotion: type),
                speech: speech, progress: progress)
    }

    func perform(_ move: Move, speech: SpeechManager, progress: ProgressStore?) {
        guard state.isLegal(move) else { return }
        let mover = state.turn
        let san = state.san(for: move)
        history.append(state)
        state = state.applying(move)
        sanList.append(san)
        movesUCI.append(move.uci)
        if mode == .bot {
            progress?.saveLastGame(movesUCI: movesUCI, playerColor: playerColor, botName: bot.name)
        }
        selected = nil
        hintMove = nil
        positionCounts[state.positionKey, default: 0] += 1

        let status = state.status(repetitionCount: positionCounts[state.positionKey] ?? 1)
        if status.isFinished {
            finish(status: status, speech: speech, progress: progress)
            return
        }

        var message = "\(mover.name) spielt \(san)."
        if state.isInCheck(state.turn) {
            message += " Schach!"
        }
        // Fehler-Warnung für den menschlichen Spieler
        if let progress, progress.warnOnBlunder,
           (mode != .bot || mover == playerColor),
           let warning = Engine.hangingWarning(after: state, movedBy: mover) {
            message += " " + warning
        }
        statusText = message
        speech.say(message)

        if mode == .codeFriend {
            _ = makeFriendCode(note: "Dein Zug!")
            statusText = "Guter Zug: \(san). Kopiere jetzt unten den neuen Code und schicke ihn deinem Freund."
            speech.say(statusText)
            return
        }
        maybeBotMove(speech: speech, progress: progress)
    }

    private func maybeBotMove(speech: SpeechManager, progress: ProgressStore?) {
        guard mode == .bot, !gameOver, state.turn != playerColor else { return }
        isBotThinking = true
        let currentState = state
        let currentBot = bot
        let gen = generation
        DispatchQueue.global(qos: .userInitiated).async {
            let move = Engine.botMove(currentState, bot: currentBot)
            DispatchQueue.main.async {
                guard gen == self.generation else { return }
                self.isBotThinking = false
                if let move {
                    self.perform(move, speech: speech, progress: progress)
                }
            }
        }
    }

    private func finish(status: GameStatus, speech: SpeechManager, progress: ProgressStore?) {
        gameOver = true
        stopTimer()
        statusText = status.text
        speech.say(status.text + " Tippe jetzt auf Partie analysieren. Die App zeigt dir deine drei wichtigsten Momente.")
        if let progress, !recordedResult {
            recordedResult = true
            if case .checkmate(let winner) = status, mode == .bot {
                progress.recordGame(won: winner == playerColor)
            } else {
                progress.recordGame(won: false)
            }
        }
    }

    func resign(speech: SpeechManager, progress: ProgressStore) {
        guard !gameOver else { return }
        let loser = mode == .bot ? playerColor : state.turn
        gameOver = true
        stopTimer()
        statusText = "\(loser.name) gibt auf. \(loser.opposite.name) gewinnt."
        speech.say(statusText)
        if !recordedResult {
            recordedResult = true
            progress.recordGame(won: false)
        }
    }

    func offerDraw(speech: SpeechManager, progress: ProgressStore) {
        guard !gameOver else { return }
        if mode == .bot {
            // Bot nimmt Remis an, wenn er nicht klar besser steht.
            let eval = Engine.evaluate(state)
            let botAdvantage = playerColor == .white ? -eval : eval
            if botAdvantage < 150 {
                gameOver = true
                stopTimer()
                statusText = "\(bot.name) nimmt das Remis an."
                drawOfferText = nil
                speech.say(statusText)
                if !recordedResult {
                    recordedResult = true
                    progress.recordGame(won: false)
                }
            } else {
                drawOfferText = "\(bot.name) lehnt ab: „Ich stehe besser!“"
                speech.say(drawOfferText ?? "")
            }
        } else {
            drawOfferText = "Remis angeboten. Der andere Spieler kann unten annehmen."
            speech.say(drawOfferText ?? "")
        }
    }

    func acceptDraw(speech: SpeechManager, progress: ProgressStore) {
        gameOver = true
        stopTimer()
        drawOfferText = nil
        statusText = "Remis. Gut gekämpft, beide!"
        speech.say(statusText)
        if !recordedResult {
            recordedResult = true
            progress.recordGame(won: false)
        }
    }

    func undo(speech: SpeechManager) {
        guard !isBotThinking, !history.isEmpty else { return }
        generation += 1
        // Gegen Bot: zwei Halbzüge zurück, damit du wieder dran bist.
        let steps = (mode == .bot && history.count >= 2) ? 2 : 1
        for _ in 0..<steps {
            guard let previous = history.popLast() else { break }
            state = previous
            if !sanList.isEmpty { sanList.removeLast() }
            if !movesUCI.isEmpty { movesUCI.removeLast() }
        }
        gameOver = false
        recordedResult = false
        selected = nil
        hintMove = nil
        statusText = "Zug zurückgenommen. \(state.turn.name) ist am Zug."
        speech.say(statusText)
    }

    func flipBoard() {
        orientation = orientation.opposite
    }

    func hint(speech: SpeechManager) {
        guard !gameOver else { return }
        let currentState = state
        let gen = generation
        isBotThinking = true
        DispatchQueue.global(qos: .userInitiated).async {
            let best = Engine.bestMove(currentState, depth: 3)
            DispatchQueue.main.async {
                guard gen == self.generation else { return }
                self.isBotThinking = false
                if let best {
                    self.hintMove = best.move
                    self.selected = best.move.from
                    let text = "Tipp: " + Engine.explain(move: best.move, in: currentState)
                    self.statusText = text
                    speech.say(text)
                }
            }
        }
    }

    // MARK: Uhr

    private func startTimer(speech: SpeechManager) {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self, !self.gameOver else { return }
            if self.state.turn == .white, let s = self.whiteSeconds {
                self.whiteSeconds = s - 1
                if s - 1 <= 0 { self.flag(color: .white, speech: speech) }
            } else if self.state.turn == .black, let s = self.blackSeconds {
                self.blackSeconds = s - 1
                if s - 1 <= 0 { self.flag(color: .black, speech: speech) }
            }
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func flag(color: PieceColor, speech: SpeechManager) {
        gameOver = true
        stopTimer()
        statusText = "Zeit um bei \(color.name). \(color.opposite.name) gewinnt."
        speech.say(statusText)
    }

    static func clockText(_ seconds: Int?) -> String {
        guard let seconds else { return "--:--" }
        let s = max(0, seconds)
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}
