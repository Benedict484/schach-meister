import SwiftUI

enum Theme {
    static let background = Color(red: 0.07, green: 0.08, blue: 0.12)
    static let card = Color(red: 0.13, green: 0.15, blue: 0.22)
    static let accent = Color(red: 0.95, green: 0.75, blue: 0.30)
    static let lightSquare = Color(red: 0.93, green: 0.85, blue: 0.68)
    static let darkSquare = Color(red: 0.45, green: 0.32, blue: 0.20)
    static let highlight = Color(red: 0.98, green: 0.85, blue: 0.35)
}

/// Das Schachbrett. Große Touch-Felder, gut für iPhone.
struct BoardView: View {
    var state: GameState
    var orientation: PieceColor = .white
    var selected: Int? = nil
    var legalTargets: [Int] = []
    var lastMove: Move? = nil
    var hintMove: Move? = nil
    var showLegalMoves: Bool = true
    var onTap: (Int) -> Void

    private var ranks: [Int] {
        orientation == .white ? Array(stride(from: 7, through: 0, by: -1)) : Array(0...7)
    }
    private var files: [Int] {
        orientation == .white ? Array(0...7) : Array(stride(from: 7, through: 0, by: -1))
    }

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let cell = size / 8
            VStack(spacing: 0) {
                ForEach(ranks, id: \.self) { rank in
                    HStack(spacing: 0) {
                        ForEach(files, id: \.self) { file in
                            squareView(file: file, rank: rank, cell: cell)
                        }
                    }
                }
            }
            .frame(width: size, height: size)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Theme.accent.opacity(0.6), lineWidth: 2)
            )
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func squareView(file: Int, rank: Int, cell: CGFloat) -> some View {
        let sq = Square.index(file: file, rank: rank)
        let isLight = (file + rank) % 2 == 1
        let piece = state.board[sq]
        let isSelected = selected == sq
        let isLast = lastMove?.from == sq || lastMove?.to == sq
        let isHint = hintMove?.from == sq || hintMove?.to == sq
        let isTarget = showLegalMoves && legalTargets.contains(sq)
        let kingInCheck = piece?.type == .king && state.isInCheck(piece!.color)

        return ZStack {
            Rectangle()
                .fill(isSelected || isHint ? Theme.highlight
                      : isLast ? Theme.highlight.opacity(0.55)
                      : isLight ? Theme.lightSquare : Theme.darkSquare)
            if kingInCheck {
                Rectangle().fill(Color.red.opacity(0.55))
            }
            if isTarget {
                if piece == nil {
                    Circle()
                        .fill(Color.black.opacity(0.25))
                        .frame(width: cell * 0.30, height: cell * 0.30)
                } else {
                    Circle()
                        .stroke(Color.red.opacity(0.8), lineWidth: 3)
                        .frame(width: cell * 0.88, height: cell * 0.88)
                }
            }
            if let piece {
                Text(piece.type.glyph)
                    .font(.system(size: cell * 0.78))
                    .foregroundColor(piece.color == .white ? .white : .black)
                    .shadow(color: piece.color == .white ? .black : .white.opacity(0.6),
                            radius: 1, x: 0, y: 1)
            }
            // Koordinaten an den Rändern
            if file == files.first {
                VStack {
                    HStack {
                        Text(String(rank + 1))
                            .font(.system(size: cell * 0.22, weight: .bold))
                            .foregroundColor(isLight ? Theme.darkSquare : Theme.lightSquare)
                            .padding(2)
                        Spacer()
                    }
                    Spacer()
                }
            }
            if rank == ranks.last {
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Text(String("abcdefgh"[String.Index(utf16Offset: file, in: "abcdefgh")]))
                            .font(.system(size: cell * 0.22, weight: .bold))
                            .foregroundColor(isLight ? Theme.darkSquare : Theme.lightSquare)
                            .padding(2)
                    }
                }
            }
        }
        .frame(width: cell, height: cell)
        .contentShape(Rectangle())
        .onTapGesture { onTap(sq) }
        .accessibilityLabel(accessibilityText(square: sq, piece: piece))
    }

    private func accessibilityText(square: Int, piece: Piece?) -> String {
        if let piece {
            return "\(Square.name(square)): \(piece.color.name) \(piece.type.germanName)"
        }
        return "\(Square.name(square)): leer"
    }
}

/// Leiste UNTER dem Brett: hier steht der gesprochene Text.
/// Niemals mitten im Spielfeld.
struct SpeechBar: View {
    @EnvironmentObject var speech: SpeechManager

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Button {
                if speech.isSpeaking {
                    speech.stop()
                } else {
                    speech.speakNow(speech.currentText)
                }
            } label: {
                Image(systemName: speech.isSpeaking ? "stop.circle.fill" : "play.circle.fill")
                    .font(.system(size: 34))
                    .foregroundColor(Theme.accent)
            }
            .accessibilityLabel(speech.isSpeaking ? "Vorlesen stoppen" : "Text vorlesen")

            Text(speech.currentText)
                .font(.body)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 16))
    }
}
