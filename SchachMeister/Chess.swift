import Foundation

// MARK: - Grundtypen

enum PieceColor: String, Codable, Equatable {
    case white, black
    var opposite: PieceColor { self == .white ? .black : .white }
    var name: String { self == .white ? "Weiß" : "Schwarz" }
}

enum PieceType: String, Codable, Equatable, CaseIterable {
    case king, queen, rook, bishop, knight, pawn

    var value: Int {
        switch self {
        case .pawn: return 100
        case .knight: return 320
        case .bishop: return 330
        case .rook: return 500
        case .queen: return 900
        case .king: return 20000
        }
    }
    /// Deutscher Buchstabe für die Notation (K, D, T, L, S).
    var germanLetter: String {
        switch self {
        case .king: return "K"
        case .queen: return "D"
        case .rook: return "T"
        case .bishop: return "L"
        case .knight: return "S"
        case .pawn: return ""
        }
    }
    var germanName: String {
        switch self {
        case .king: return "König"
        case .queen: return "Dame"
        case .rook: return "Turm"
        case .bishop: return "Läufer"
        case .knight: return "Springer"
        case .pawn: return "Bauer"
        }
    }
    var glyph: String {
        switch self {
        case .king: return "♚"
        case .queen: return "♛"
        case .rook: return "♜"
        case .bishop: return "♝"
        case .knight: return "♞"
        case .pawn: return "♟"
        }
    }
    var fenLetter: Character {
        switch self {
        case .king: return "k"
        case .queen: return "q"
        case .rook: return "r"
        case .bishop: return "b"
        case .knight: return "n"
        case .pawn: return "p"
        }
    }
    static func fromFen(_ c: Character) -> PieceType? {
        switch Character(c.lowercased()) {
        case "k": return .king
        case "q": return .queen
        case "r": return .rook
        case "b": return .bishop
        case "n": return .knight
        case "p": return .pawn
        default: return nil
        }
    }
}

struct Piece: Equatable, Codable, Hashable {
    var type: PieceType
    var color: PieceColor
}

struct Move: Equatable, Codable, Hashable {
    var from: Int
    var to: Int
    var promotion: PieceType? = nil

    var uci: String {
        var s = Square.name(from) + Square.name(to)
        if let p = promotion {
            switch p {
            case .queen: s += "q"
            case .rook: s += "r"
            case .bishop: s += "b"
            case .knight: s += "n"
            default: break
            }
        }
        return s
    }
    static func fromUCI(_ text: String) -> Move? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard t.count == 4 || t.count == 5,
              let from = Square.parse(String(t.prefix(2))),
              let to = Square.parse(String(t.dropFirst(2).prefix(2))) else { return nil }
        var promo: PieceType? = nil
        if t.count == 5 {
            switch t.last {
            case "q", "d": promo = .queen
            case "r", "t": promo = .rook
            case "b", "l": promo = .bishop
            case "n", "s": promo = .knight
            default: return nil
            }
        }
        return Move(from: from, to: to, promotion: promo)
    }
}

enum Square {
    static func file(_ sq: Int) -> Int { sq % 8 }          // 0 = a … 7 = h
    static func rank(_ sq: Int) -> Int { sq / 8 }          // 0 = Reihe 1 … 7 = Reihe 8
    static func index(file: Int, rank: Int) -> Int { rank * 8 + file }
    static func inside(file: Int, rank: Int) -> Bool { (0..<8).contains(file) && (0..<8).contains(rank) }
    static func name(_ sq: Int) -> String {
        let files = ["a", "b", "c", "d", "e", "f", "g", "h"]
        return files[file(sq)] + String(rank(sq) + 1)
    }
    static func parse(_ text: String) -> Int? {
        let chars = Array(text.lowercased())
        guard chars.count == 2, let f = "abcdefgh".firstIndex(of: chars[0]),
              let r = Int(String(chars[1])), (1...8).contains(r) else { return nil }
        return index(file: "abcdefgh".distance(from: "abcdefgh".startIndex, to: f), rank: r - 1)
    }
}

struct CastlingRights: Equatable, Codable {
    var whiteKing = true
    var whiteQueen = true
    var blackKing = true
    var blackQueen = true
}

enum GameStatus: Equatable {
    case ongoing
    case checkmate(winner: PieceColor)
    case stalemate
    case draw(reason: String)

    var isFinished: Bool { self != .ongoing }
    var text: String {
        switch self {
        case .ongoing: return "Partie läuft"
        case .checkmate(let w): return "Schachmatt! \(w.name) gewinnt."
        case .stalemate: return "Patt – die Partie ist remis."
        case .draw(let r): return "Remis: \(r)"
        }
    }
}

// MARK: - Spielzustand

struct GameState: Equatable {
    var board: [Piece?]           // 64 Felder, Index 0 = a1, 63 = h8
    var turn: PieceColor
    var castling: CastlingRights
    var enPassant: Int?           // Feld, das en passant geschlagen werden kann
    var halfmoveClock: Int        // Halbzüge ohne Bauernzug/Schlagen (50-Züge-Regel)
    var fullmoveNumber: Int

    static var initial: GameState {
        GameState(fen: "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1")!
    }

    init(board: [Piece?], turn: PieceColor, castling: CastlingRights,
         enPassant: Int?, halfmoveClock: Int, fullmoveNumber: Int) {
        self.board = board
        self.turn = turn
        self.castling = castling
        self.enPassant = enPassant
        self.halfmoveClock = halfmoveClock
        self.fullmoveNumber = fullmoveNumber
    }

    init?(fen: String) {
        let parts = fen.split(separator: " ").map(String.init)
        guard parts.count >= 2 else { return nil }
        var board = [Piece?](repeating: nil, count: 64)
        let rows = parts[0].split(separator: "/")
        guard rows.count == 8 else { return nil }
        for (rowIndex, row) in rows.enumerated() {
            let rank = 7 - rowIndex
            var file = 0
            for ch in row {
                if let n = Int(String(ch)) {
                    file += n
                } else if let type = PieceType.fromFen(ch) {
                    guard file < 8 else { return nil }
                    let color: PieceColor = ch.isUppercase ? .white : .black
                    board[Square.index(file: file, rank: rank)] = Piece(type: type, color: color)
                    file += 1
                } else { return nil }
            }
            guard file == 8 else { return nil }
        }
        self.board = board
        self.turn = parts[1] == "b" ? .black : .white
        var rights = CastlingRights(whiteKing: false, whiteQueen: false, blackKing: false, blackQueen: false)
        if parts.count > 2 {
            rights.whiteKing = parts[2].contains("K")
            rights.whiteQueen = parts[2].contains("Q")
            rights.blackKing = parts[2].contains("k")
            rights.blackQueen = parts[2].contains("q")
        }
        self.castling = rights
        self.enPassant = parts.count > 3 ? Square.parse(parts[3]) : nil
        self.halfmoveClock = parts.count > 4 ? (Int(parts[4]) ?? 0) : 0
        self.fullmoveNumber = parts.count > 5 ? (Int(parts[5]) ?? 1) : 1
    }

    var fen: String {
        var rows: [String] = []
        for rank in stride(from: 7, through: 0, by: -1) {
            var row = ""
            var empty = 0
            for file in 0..<8 {
                if let p = board[Square.index(file: file, rank: rank)] {
                    if empty > 0 { row += String(empty); empty = 0 }
                    let letter = String(p.type.fenLetter)
                    row += p.color == .white ? letter.uppercased() : letter
                } else {
                    empty += 1
                }
            }
            if empty > 0 { row += String(empty) }
            rows.append(row)
        }
        var castle = ""
        if castling.whiteKing { castle += "K" }
        if castling.whiteQueen { castle += "Q" }
        if castling.blackKing { castle += "k" }
        if castling.blackQueen { castle += "q" }
        if castle.isEmpty { castle = "-" }
        let ep = enPassant.map { Square.name($0) } ?? "-"
        return rows.joined(separator: "/") + " " + (turn == .white ? "w" : "b")
            + " " + castle + " " + ep + " " + String(halfmoveClock) + " " + String(fullmoveNumber)
    }

    /// Schlüssel für die dreifache Stellungswiederholung.
    var positionKey: String {
        let f = fen.split(separator: " ")
        return f.prefix(4).joined(separator: " ")
    }

    func piece(at sq: Int) -> Piece? {
        guard (0..<64).contains(sq) else { return nil }
        return board[sq]
    }

    func kingSquare(_ color: PieceColor) -> Int? {
        for i in 0..<64 {
            if let p = board[i], p.type == .king, p.color == color { return i }
        }
        return nil
    }

    // MARK: Angriffserkennung

    func isSquareAttacked(_ sq: Int, by attacker: PieceColor) -> Bool {
        let f = Square.file(sq), r = Square.rank(sq)
        // Bauern
        let pawnRank = attacker == .white ? r - 1 : r + 1
        for df in [-1, 1] {
            let pf = f + df
            if Square.inside(file: pf, rank: pawnRank),
               let p = board[Square.index(file: pf, rank: pawnRank)],
               p.color == attacker, p.type == .pawn { return true }
        }
        // Springer
        for (df, dr) in [(1,2),(2,1),(-1,2),(-2,1),(1,-2),(2,-1),(-1,-2),(-2,-1)] {
            let nf = f + df, nr = r + dr
            if Square.inside(file: nf, rank: nr),
               let p = board[Square.index(file: nf, rank: nr)],
               p.color == attacker, p.type == .knight { return true }
        }
        // König
        for df in -1...1 {
            for dr in -1...1 where !(df == 0 && dr == 0) {
                let nf = f + df, nr = r + dr
                if Square.inside(file: nf, rank: nr),
                   let p = board[Square.index(file: nf, rank: nr)],
                   p.color == attacker, p.type == .king { return true }
            }
        }
        // Gleitfiguren: Turm/Dame gerade, Läufer/Dame diagonal
        let straight = [(1,0),(-1,0),(0,1),(0,-1)]
        let diagonal = [(1,1),(1,-1),(-1,1),(-1,-1)]
        for (df, dr) in straight {
            var nf = f + df, nr = r + dr
            while Square.inside(file: nf, rank: nr) {
                if let p = board[Square.index(file: nf, rank: nr)] {
                    if p.color == attacker && (p.type == .rook || p.type == .queen) { return true }
                    break
                }
                nf += df; nr += dr
            }
        }
        for (df, dr) in diagonal {
            var nf = f + df, nr = r + dr
            while Square.inside(file: nf, rank: nr) {
                if let p = board[Square.index(file: nf, rank: nr)] {
                    if p.color == attacker && (p.type == .bishop || p.type == .queen) { return true }
                    break
                }
                nf += df; nr += dr
            }
        }
        return false
    }

    func isInCheck(_ color: PieceColor) -> Bool {
        guard let k = kingSquare(color) else { return false }
        return isSquareAttacked(k, by: color.opposite)
    }

    // MARK: Zugerzeugung

    func pseudoLegalMoves(for color: PieceColor) -> [Move] {
        var moves: [Move] = []
        for sq in 0..<64 {
            guard let piece = board[sq], piece.color == color else { continue }
            let f = Square.file(sq), r = Square.rank(sq)
            switch piece.type {
            case .pawn:
                let dir = color == .white ? 1 : -1
                let startRank = color == .white ? 1 : 6
                let promoRank = color == .white ? 7 : 0
                func addPawnMove(to: Int) {
                    if Square.rank(to) == promoRank {
                        for promo in [PieceType.queen, .rook, .bishop, .knight] {
                            moves.append(Move(from: sq, to: to, promotion: promo))
                        }
                    } else {
                        moves.append(Move(from: sq, to: to))
                    }
                }
                let oneRank = r + dir
                if Square.inside(file: f, rank: oneRank),
                   board[Square.index(file: f, rank: oneRank)] == nil {
                    addPawnMove(to: Square.index(file: f, rank: oneRank))
                    let twoRank = r + 2 * dir
                    if r == startRank, board[Square.index(file: f, rank: twoRank)] == nil {
                        moves.append(Move(from: sq, to: Square.index(file: f, rank: twoRank)))
                    }
                }
                for df in [-1, 1] {
                    let nf = f + df, nr = r + dir
                    guard Square.inside(file: nf, rank: nr) else { continue }
                    let target = Square.index(file: nf, rank: nr)
                    if let victim = board[target], victim.color != color {
                        addPawnMove(to: target)
                    } else if board[target] == nil, enPassant == target {
                        moves.append(Move(from: sq, to: target))
                    }
                }
            case .knight, .king:
                let offsets: [(Int, Int)] = piece.type == .knight
                    ? [(1,2),(2,1),(-1,2),(-2,1),(1,-2),(2,-1),(-1,-2),(-2,-1)]
                    : [(1,0),(-1,0),(0,1),(0,-1),(1,1),(1,-1),(-1,1),(-1,-1)]
                for (df, dr) in offsets {
                    let nf = f + df, nr = r + dr
                    guard Square.inside(file: nf, rank: nr) else { continue }
                    let target = Square.index(file: nf, rank: nr)
                    if board[target]?.color != color {
                        moves.append(Move(from: sq, to: target))
                    }
                }
                if piece.type == .king {
                    moves.append(contentsOf: castlingMoves(color: color, kingSquare: sq))
                }
            case .bishop, .rook, .queen:
                var dirs: [(Int, Int)] = []
                if piece.type != .bishop { dirs += [(1,0),(-1,0),(0,1),(0,-1)] }
                if piece.type != .rook { dirs += [(1,1),(1,-1),(-1,1),(-1,-1)] }
                for (df, dr) in dirs {
                    var nf = f + df, nr = r + dr
                    while Square.inside(file: nf, rank: nr) {
                        let target = Square.index(file: nf, rank: nr)
                        if let occupant = board[target] {
                            if occupant.color != color {
                                moves.append(Move(from: sq, to: target))
                            }
                            break
                        }
                        moves.append(Move(from: sq, to: target))
                        nf += df; nr += dr
                    }
                }
            }
        }
        return moves
    }

    private func castlingMoves(color: PieceColor, kingSquare sq: Int) -> [Move] {
        var result: [Move] = []
        let home = color == .white ? 0 : 7
        guard sq == Square.index(file: 4, rank: home) else { return result }
        let enemy = color.opposite
        func empty(_ file: Int) -> Bool { board[Square.index(file: file, rank: home)] == nil }
        func safe(_ file: Int) -> Bool { !isSquareAttacked(Square.index(file: file, rank: home), by: enemy) }
        func rookAt(_ file: Int) -> Bool {
            if let p = board[Square.index(file: file, rank: home)] {
                return p.type == .rook && p.color == color
            }
            return false
        }
        let kingSide = color == .white ? castling.whiteKing : castling.blackKing
        let queenSide = color == .white ? castling.whiteQueen : castling.blackQueen
        if kingSide, rookAt(7), empty(5), empty(6), safe(4), safe(5), safe(6) {
            result.append(Move(from: sq, to: Square.index(file: 6, rank: home)))
        }
        if queenSide, rookAt(0), empty(1), empty(2), empty(3), safe(4), safe(3), safe(2) {
            result.append(Move(from: sq, to: Square.index(file: 2, rank: home)))
        }
        return result
    }

    func legalMoves(for color: PieceColor? = nil) -> [Move] {
        let side = color ?? turn
        return pseudoLegalMoves(for: side).filter { move in
            let next = applying(move)
            return !next.isInCheck(side)
        }
    }

    func legalMoves(from sq: Int) -> [Move] {
        legalMoves().filter { $0.from == sq }
    }

    func isLegal(_ move: Move) -> Bool {
        legalMoves().contains(move)
    }

    // MARK: Zug ausführen

    func applying(_ move: Move) -> GameState {
        var next = self
        guard let piece = board[move.from] else { return next }
        let captured = board[move.to]
        let isEnPassantCapture = piece.type == .pawn && captured == nil
            && enPassant == move.to && Square.file(move.from) != Square.file(move.to)

        next.board[move.from] = nil
        if isEnPassantCapture {
            let victimSquare = Square.index(file: Square.file(move.to), rank: Square.rank(move.from))
            next.board[victimSquare] = nil
        }
        var placed = piece
        if piece.type == .pawn, let promo = move.promotion {
            placed = Piece(type: promo, color: piece.color)
        }
        next.board[move.to] = placed

        // Rochade: Turm mitziehen
        if piece.type == .king, abs(Square.file(move.to) - Square.file(move.from)) == 2 {
            let rank = Square.rank(move.from)
            if Square.file(move.to) == 6 {
                next.board[Square.index(file: 5, rank: rank)] = next.board[Square.index(file: 7, rank: rank)]
                next.board[Square.index(file: 7, rank: rank)] = nil
            } else if Square.file(move.to) == 2 {
                next.board[Square.index(file: 3, rank: rank)] = next.board[Square.index(file: 0, rank: rank)]
                next.board[Square.index(file: 0, rank: rank)] = nil
            }
        }

        // Rochaderechte aktualisieren
        if piece.type == .king {
            if piece.color == .white { next.castling.whiteKing = false; next.castling.whiteQueen = false }
            else { next.castling.blackKing = false; next.castling.blackQueen = false }
        }
        func clearRight(forRookSquare sq: Int) {
            switch sq {
            case Square.index(file: 0, rank: 0): next.castling.whiteQueen = false
            case Square.index(file: 7, rank: 0): next.castling.whiteKing = false
            case Square.index(file: 0, rank: 7): next.castling.blackQueen = false
            case Square.index(file: 7, rank: 7): next.castling.blackKing = false
            default: break
            }
        }
        if piece.type == .rook { clearRight(forRookSquare: move.from) }
        if captured?.type == .rook { clearRight(forRookSquare: move.to) }

        // En-passant-Feld setzen
        next.enPassant = nil
        if piece.type == .pawn, abs(Square.rank(move.to) - Square.rank(move.from)) == 2 {
            let midRank = (Square.rank(move.to) + Square.rank(move.from)) / 2
            next.enPassant = Square.index(file: Square.file(move.from), rank: midRank)
        }

        if piece.type == .pawn || captured != nil || isEnPassantCapture {
            next.halfmoveClock = 0
        } else {
            next.halfmoveClock = halfmoveClock + 1
        }
        if turn == .black { next.fullmoveNumber = fullmoveNumber + 1 }
        next.turn = turn.opposite
        return next
    }

    // MARK: Partieende

    var hasInsufficientMaterial: Bool {
        let pieces = board.compactMap { $0 }.filter { $0.type != .king }
        if pieces.isEmpty { return true }
        if pieces.count == 1, pieces[0].type == .bishop || pieces[0].type == .knight { return true }
        if pieces.count == 2, pieces.allSatisfy({ $0.type == .bishop }) {
            // Zwei Läufer auf gleicher Feldfarbe: kein Matt möglich (vereinfacht)
            var colors: [Int] = []
            for i in 0..<64 where board[i]?.type == .bishop {
                colors.append((Square.file(i) + Square.rank(i)) % 2)
            }
            if colors.count == 2, colors[0] == colors[1] { return true }
        }
        return false
    }

    func status(repetitionCount: Int = 1) -> GameStatus {
        let moves = legalMoves()
        if moves.isEmpty {
            if isInCheck(turn) { return .checkmate(winner: turn.opposite) }
            return .stalemate
        }
        if halfmoveClock >= 100 { return .draw(reason: "50 Züge ohne Bauernzug oder Schlagen.") }
        if repetitionCount >= 3 { return .draw(reason: "Dreifache Stellungswiederholung.") }
        if hasInsufficientMaterial { return .draw(reason: "Zu wenig Material für ein Matt.") }
        return .ongoing
    }

    // MARK: Deutsche Notation

    func san(for move: Move) -> String {
        guard let piece = board[move.from] else { return move.uci }
        if piece.type == .king, abs(Square.file(move.to) - Square.file(move.from)) == 2 {
            var text = Square.file(move.to) == 6 ? "0-0" : "0-0-0"
            text += checkSuffix(after: move)
            return text
        }
        let isCapture = board[move.to] != nil
            || (piece.type == .pawn && enPassant == move.to && Square.file(move.from) != Square.file(move.to))
        var text = ""
        if piece.type == .pawn {
            if isCapture {
                text += String("abcdefgh"[String.Index(utf16Offset: Square.file(move.from), in: "abcdefgh")])
                text += "x"
            }
            text += Square.name(move.to)
            if let promo = move.promotion {
                text += "=" + promo.germanLetter
            }
        } else {
            text += piece.type.germanLetter
            // Unterscheidung, wenn eine andere gleiche Figur auch dorthin kann
            let others = legalMoves().filter {
                $0.to == move.to && $0.from != move.from && board[$0.from]?.type == piece.type
            }
            if !others.isEmpty {
                let sameFile = others.contains { Square.file($0.from) == Square.file(move.from) }
                let sameRank = others.contains { Square.rank($0.from) == Square.rank(move.from) }
                if !sameFile {
                    text += String("abcdefgh"[String.Index(utf16Offset: Square.file(move.from), in: "abcdefgh")])
                } else if !sameRank {
                    text += String(Square.rank(move.from) + 1)
                } else {
                    text += Square.name(move.from)
                }
            }
            if isCapture { text += "x" }
            text += Square.name(move.to)
        }
        text += checkSuffix(after: move)
        return text
    }

    private func checkSuffix(after move: Move) -> String {
        let next = applying(move)
        if next.legalMoves().isEmpty, next.isInCheck(next.turn) { return "#" }
        if next.isInCheck(next.turn) { return "+" }
        return ""
    }

    /// Geschlagene Figuren einer Farbe (Figuren, die diese Farbe verloren hat).
    func capturedPieces(of color: PieceColor) -> [PieceType] {
        let start: [PieceType: Int] = [.pawn: 8, .knight: 2, .bishop: 2, .rook: 2, .queen: 1, .king: 1]
        var current: [PieceType: Int] = [:]
        for p in board.compactMap({ $0 }) where p.color == color {
            current[p.type, default: 0] += 1
        }
        var lost: [PieceType] = []
        for type in [PieceType.queen, .rook, .bishop, .knight, .pawn] {
            let missing = (start[type] ?? 0) - (current[type] ?? 0)
            if missing > 0 {
                lost.append(contentsOf: Array(repeating: type, count: missing))
            }
        }
        return lost
    }

    /// Materialvorteil in Bauerneinheiten aus Sicht von Weiß (positiv = Weiß besser).
    var materialBalance: Int {
        var sum = 0
        for p in board.compactMap({ $0 }) where p.type != .king {
            sum += p.color == .white ? p.type.value : -p.type.value
        }
        return sum / 100
    }
}
