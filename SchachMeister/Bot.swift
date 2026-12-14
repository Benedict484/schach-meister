import Foundation

struct Bot: Identifiable, Equatable, Hashable {
    var id: String
    var name: String
    var rating: Int
    var depth: Int
    /// Wahrscheinlichkeit (0…1), dass der Bot einen schwachen Zug macht.
    var blunderChance: Double
    /// Wie viele Punkte (Centibauern) ein Zug schlechter sein darf und trotzdem gewählt wird.
    var randomness: Int
    var description: String
    var symbol: String
}

enum Bots {
    static let all: [Bot] = [
        Bot(id: "pip", name: "Pip, der Anfänger", rating: 400, depth: 1, blunderChance: 0.45, randomness: 350,
            description: "Macht noch viele Fehler. Perfekt für deine ersten Siege.", symbol: "🐣"),
        Bot(id: "luna", name: "Luna", rating: 700, depth: 1, blunderChance: 0.25, randomness: 220,
            description: "Kennt die Regeln und schlägt gern Figuren. Aber sie übersieht viel.", symbol: "🌙"),
        Bot(id: "finn", name: "Finn", rating: 1000, depth: 2, blunderChance: 0.12, randomness: 130,
            description: "Spielt schon einfache Taktiken. Pass auf Gabeln auf!", symbol: "🦊"),
        Bot(id: "mara", name: "Mara", rating: 1300, depth: 2, blunderChance: 0.05, randomness: 70,
            description: "Solide Spielerin. Verschenkt fast nie eine Figur.", symbol: "🐺"),
        Bot(id: "theo", name: "Theo", rating: 1600, depth: 3, blunderChance: 0.02, randomness: 35,
            description: "Rechnet mehrere Züge voraus und bestraft Fehler.", symbol: "🦉"),
        Bot(id: "vera", name: "Vera, die Meisterin", rating: 1900, depth: 3, blunderChance: 0.0, randomness: 12,
            description: "Sehr stark. Du brauchst einen Plan, um sie zu schlagen.", symbol: "👑"),
        Bot(id: "kaizer", name: "KAIZER", rating: 2200, depth: 4, blunderChance: 0.0, randomness: 0,
            description: "Die stärkste Maschine in dieser App. Fast fehlerfrei.", symbol: "🤖"),
        Bot(id: "legende", name: "Die Legende", rating: 2400, depth: 4, blunderChance: 0.0, randomness: 0,
            description: "Rechnet am tiefsten. Für alle, die wirklich die Besten werden wollen.", symbol: "🏆")
    ]
}

/// Schach-Engine: Minimax mit Alpha-Beta-Suche und Bewertungsfunktion.
enum Engine {
    private static var nodeCount = 0
    private static var nodeLimit = 250_000

    // Positionstabellen (aus Sicht von Weiß, Reihe 8 zuerst)
    private static let pawnTable: [Int] = [
        0,0,0,0,0,0,0,0,
        50,50,50,50,50,50,50,50,
        10,10,20,30,30,20,10,10,
        5,5,10,25,25,10,5,5,
        0,0,0,20,20,0,0,0,
        5,-5,-10,0,0,-10,-5,5,
        5,10,10,-20,-20,10,10,5,
        0,0,0,0,0,0,0,0
    ]
    private static let knightTable: [Int] = [
        -50,-40,-30,-30,-30,-30,-40,-50,
        -40,-20,0,0,0,0,-20,-40,
        -30,0,10,15,15,10,0,-30,
        -30,5,15,20,20,15,5,-30,
        -30,0,15,20,20,15,0,-30,
        -30,5,10,15,15,10,5,-30,
        -40,-20,0,5,5,0,-20,-40,
        -50,-40,-30,-30,-30,-30,-40,-50
    ]
    private static let bishopTable: [Int] = [
        -20,-10,-10,-10,-10,-10,-10,-20,
        -10,0,0,0,0,0,0,-10,
        -10,0,5,10,10,5,0,-10,
        -10,5,5,10,10,5,5,-10,
        -10,0,10,10,10,10,0,-10,
        -10,10,10,10,10,10,10,-10,
        -10,5,0,0,0,0,5,-10,
        -20,-10,-10,-10,-10,-10,-10,-20
    ]
    private static let rookTable: [Int] = [
        0,0,0,0,0,0,0,0,
        5,10,10,10,10,10,10,5,
        -5,0,0,0,0,0,0,-5,
        -5,0,0,0,0,0,0,-5,
        -5,0,0,0,0,0,0,-5,
        -5,0,0,0,0,0,0,-5,
        -5,0,0,0,0,0,0,-5,
        0,0,0,5,5,0,0,0
    ]
    private static let queenTable: [Int] = [
        -20,-10,-10,-5,-5,-10,-10,-20,
        -10,0,0,0,0,0,0,-10,
        -10,0,5,5,5,5,0,-10,
        -5,0,5,5,5,5,0,-5,
        0,0,5,5,5,5,0,-5,
        -10,5,5,5,5,5,0,-10,
        -10,0,5,0,0,0,0,-10,
        -20,-10,-10,-5,-5,-10,-10,-20
    ]
    private static let kingTable: [Int] = [
        -30,-40,-40,-50,-50,-40,-40,-30,
        -30,-40,-40,-50,-50,-40,-40,-30,
        -30,-40,-40,-50,-50,-40,-40,-30,
        -30,-40,-40,-50,-50,-40,-40,-30,
        -20,-30,-30,-40,-40,-30,-30,-20,
        -10,-20,-20,-20,-20,-20,-20,-10,
        20,20,0,0,0,0,20,20,
        20,30,10,0,0,10,30,20
    ]

    private static func table(for type: PieceType) -> [Int] {
        switch type {
        case .pawn: return pawnTable
        case .knight: return knightTable
        case .bishop: return bishopTable
        case .rook: return rookTable
        case .queen: return queenTable
        case .king: return kingTable
        }
    }

    /// Bewertung in Centibauern aus Sicht von Weiß (positiv = Weiß steht besser).
    static func evaluate(_ state: GameState) -> Int {
        var score = 0
        for sq in 0..<64 {
            guard let piece = state.board[sq] else { continue }
            let file = Square.file(sq)
            let rank = Square.rank(sq)
            // Tabelle ist von Reihe 8 nach Reihe 1 geschrieben.
            let tableIndex = piece.color == .white
                ? (7 - rank) * 8 + file
                : rank * 8 + file
            let value = piece.type.value + table(for: piece.type)[tableIndex]
            score += piece.color == .white ? value : -value
        }
        return score
    }

    private static func ordered(_ moves: [Move], in state: GameState) -> [Move] {
        moves.sorted { a, b in
            score(move: a, in: state) > score(move: b, in: state)
        }
    }

    private static func score(move: Move, in state: GameState) -> Int {
        var s = 0
        if let victim = state.board[move.to] {
            s += 10 * victim.type.value - (state.board[move.from]?.type.value ?? 0) / 10
        }
        if move.promotion != nil { s += 900 }
        return s
    }

    /// Ruhesuche: nur Schlagzüge weiterrechnen, damit die Engine nicht
    /// mitten in einem Abtausch aufhört zu schauen.
    private static func quiescence(_ state: GameState, alpha: Int, beta: Int) -> Int {
        nodeCount += 1
        let standPat = (state.turn == .white ? 1 : -1) * evaluate(state)
        if nodeCount > nodeLimit { return standPat }
        if standPat >= beta { return beta }
        var alpha = alpha
        if standPat > alpha { alpha = standPat }
        let captures = ordered(state.legalMoves().filter { state.board[$0.to] != nil || $0.promotion != nil }, in: state)
        for move in captures {
            let score = -quiescence(state.applying(move), alpha: -beta, beta: -alpha)
            if score >= beta { return beta }
            if score > alpha { alpha = score }
        }
        return alpha
    }

    private static func search(_ state: GameState, depth: Int, alpha: Int, beta: Int, ply: Int) -> Int {
        nodeCount += 1
        if nodeCount > nodeLimit {
            return (state.turn == .white ? 1 : -1) * evaluate(state)
        }
        if depth == 0 {
            return quiescence(state, alpha: alpha, beta: beta)
        }
        let moves = ordered(state.legalMoves(), in: state)
        if moves.isEmpty {
            if state.isInCheck(state.turn) { return -100_000 + ply }  // Matt, schnelleres Matt ist besser
            return 0 // Patt
        }
        if state.halfmoveClock >= 100 || state.hasInsufficientMaterial { return 0 }
        var alpha = alpha
        for move in moves {
            let score = -search(state.applying(move), depth: depth - 1, alpha: -beta, beta: -alpha, ply: ply + 1)
            if score >= beta { return beta }
            if score > alpha { alpha = score }
        }
        return alpha
    }

    /// Alle Züge mit Bewertung (aus Sicht der Seite am Zug), bester zuerst.
    static func rankedMoves(_ state: GameState, depth: Int) -> [(move: Move, score: Int)] {
        nodeCount = 0
        nodeLimit = depth >= 4 ? 400_000 : 200_000
        let moves = ordered(state.legalMoves(), in: state)
        var results: [(move: Move, score: Int)] = []
        for move in moves {
            let next = state.applying(move)
            let score: Int
            if depth <= 1 {
                score = -(next.turn == .white ? 1 : -1) * evaluate(next)
            } else {
                score = -search(next, depth: depth - 1, alpha: -200_000, beta: 200_000, ply: 1)
            }
            results.append((move: move, score: score))
        }
        return results.sorted { $0.score > $1.score }
    }

    static func bestMove(_ state: GameState, depth: Int = 3) -> (move: Move, score: Int)? {
        rankedMoves(state, depth: depth).first
    }

    /// Zugwahl eines Bots mit eingestellter Stärke und Fehlerquote.
    static func botMove(_ state: GameState, bot: Bot) -> Move? {
        let ranked = rankedMoves(state, depth: bot.depth)
        guard let best = ranked.first else { return nil }
        // Schwache Bots machen manchmal einen echten Fehler.
        if bot.blunderChance > 0, Double.random(in: 0..<1) < bot.blunderChance, ranked.count > 3 {
            let weakPool = Array(ranked.dropFirst(min(3, ranked.count - 1)))
            if let pick = weakPool.randomElement() { return pick.move }
        }
        // Aus allen Zügen wählen, die nah am besten Zug sind.
        let pool = ranked.filter { $0.score >= best.score - bot.randomness }
        return pool.randomElement()?.move ?? best.move
    }

    /// Einfache deutsche Erklärung, warum ein Zug gut ist.
    static func explain(move: Move, in state: GameState) -> String {
        guard let piece = state.board[move.from] else { return "Das ist ein guter Zug." }
        let san = state.san(for: move)
        let next = state.applying(move)
        if san.hasSuffix("#") {
            return "\(san) ist Schachmatt. Die Partie ist sofort gewonnen!"
        }
        if let victim = state.board[move.to] {
            return "\(san) schlägt \(victim.color == .white ? "die weiße" : "die schwarze") Figur \(victim.type.germanName) und gewinnt Material."
        }
        if piece.type == .king, abs(Square.file(move.to) - Square.file(move.from)) == 2 {
            return "Rochade! Dein König steht danach sicher hinter den Bauern und der Turm kommt ins Spiel."
        }
        if move.promotion != nil {
            return "\(san): Dein Bauer wird zur Dame. Das ist fast immer der stärkste Zug."
        }
        if san.hasSuffix("+") {
            return "\(san) gibt Schach. Der Gegner muss sofort reagieren und kann seinen Plan nicht spielen."
        }
        let center = [Square.index(file: 3, rank: 3), Square.index(file: 4, rank: 3),
                      Square.index(file: 3, rank: 4), Square.index(file: 4, rank: 4)]
        if center.contains(move.to) {
            return "\(san) besetzt das Zentrum. Von dort kontrolliert deine Figur die meisten Felder."
        }
        if (piece.type == .knight || piece.type == .bishop), Square.rank(move.from) == (piece.color == .white ? 0 : 7) {
            return "\(san) entwickelt eine Figur. Bring alle Figuren ins Spiel, bevor du angreifst."
        }
        if next.isInCheck(next.turn) {
            return "\(san) setzt den gegnerischen König unter Druck."
        }
        return "\(san) ist der stärkste Zug in dieser Stellung. Er verbessert deine Position und gibt dem Gegner keine Chance."
    }

    /// Prüft nach einem Zug, ob eine wertvolle Figur ungedeckt hängt.
    /// Gibt einen Warntext zurück oder nil.
    static func hangingWarning(after state: GameState, movedBy color: PieceColor) -> String? {
        // Gegner am Zug: kann er etwas Wertvolles einfach schlagen?
        var worst: (victim: PieceType, square: Int, gain: Int)? = nil
        for move in state.legalMoves() {
            guard let victim = state.board[move.to], victim.color == color else { continue }
            // Lohnt sich der Schlag? (Angreifer billiger oder Feld ungedeckt)
            let attackerValue = state.board[move.from]?.type.value ?? 0
            let defended = state.isSquareAttacked(move.to, by: color)
            let gain = defended ? victim.type.value - attackerValue : victim.type.value
            if gain >= 250, worst == nil || gain > worst!.gain {
                worst = (victim.type, move.to, gain)
            }
        }
        if let worst {
            return "Vorsicht! Deine Figur \(worst.victim.germanName) auf \(Square.name(worst.square)) hängt. Der Gegner kann sie einfach schlagen."
        }
        return nil
    }
}
