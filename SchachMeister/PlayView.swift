import SwiftUI
import UIKit

struct PlayView: View {
    @EnvironmentObject var speech: SpeechManager
    @EnvironmentObject var progress: ProgressStore
    @StateObject var game = GameViewModel()

    @State private var selectedMode: PlayMode = .bot
    @State private var selectedBot: Bot = Bots.all[2]
    @State private var playAsWhite = true
    @State private var friendWhiteName = "Benedict"
    @State private var friendBlackName = "Freund"
    @State private var importText = ""
    @State private var showSetup = true

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    if showSetup {
                        setupCard
                    }
                    playerBar(top: true)
                    BoardView(state: game.state,
                              orientation: game.orientation,
                              selected: game.selected,
                              legalTargets: game.legalTargets,
                              lastMove: game.lastMove,
                              hintMove: game.hintMove,
                              showLegalMoves: progress.showLegalMoves) { square in
                        game.tap(square: square, speech: speech, progress: progress)
                    }
                    playerBar(top: false)
                    SpeechBar()
                    if game.isBotThinking {
                        HStack {
                            ProgressView().tint(Theme.accent)
                            Text("Bot denkt nach …").foregroundColor(.white)
                        }
                    }
                    controls
                    if game.mode == .codeFriend {
                        codeCard
                    }
                    moveList
                }
                .padding()
            }
            .background(Theme.background.ignoresSafeArea())
            .navigationTitle("Spielen")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(showSetup ? "Setup zu" : "Neues Spiel") {
                        showSetup.toggle()
                    }
                    .foregroundColor(Theme.accent)
                }
            }
            .confirmationDialog("Bauer verwandeln in:", isPresented: promotionBinding, titleVisibility: .visible) {
                Button("Dame ♛") { game.choosePromotion(.queen, speech: speech, progress: progress) }
                Button("Turm ♜") { game.choosePromotion(.rook, speech: speech, progress: progress) }
                Button("Läufer ♝") { game.choosePromotion(.bishop, speech: speech, progress: progress) }
                Button("Springer ♞") { game.choosePromotion(.knight, speech: speech, progress: progress) }
                Button("Abbrechen", role: .cancel) { game.pendingPromotion = nil }
            }
        }
    }

    private var promotionBinding: Binding<Bool> {
        Binding(get: { game.pendingPromotion != nil },
                set: { if !$0 { game.pendingPromotion = nil } })
    }

    private var setupCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Text("Neues Spiel").font(.headline).foregroundColor(.white)
                Picker("Modus", selection: $selectedMode) {
                    ForEach(PlayMode.allCases, id: \.self) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)

                if selectedMode == .bot {
                    Picker("Bot", selection: $selectedBot) {
                        ForEach(Bots.all) { bot in
                            Text("\(bot.symbol) \(bot.name) (\(bot.rating))").tag(bot)
                        }
                    }
                    .pickerStyle(.menu)
                    .foregroundColor(Theme.accent)
                    Text(selectedBot.description)
                        .font(.subheadline).foregroundColor(.white.opacity(0.8))
                    Toggle("Ich spiele Weiß", isOn: $playAsWhite)
                        .foregroundColor(.white)
                } else {
                    TextField("Name Weiß", text: $friendWhiteName)
                        .textFieldStyle(.roundedBorder)
                    TextField("Name Schwarz", text: $friendBlackName)
                        .textFieldStyle(.roundedBorder)
                    if selectedMode == .codeFriend {
                        Text("So geht Fernspiel ohne Server: Einer startet, macht einen Zug und schickt den Code (unten) per Nachricht an den Freund. Der Freund fügt den Code hier ein, zieht und schickt den neuen Code zurück.")
                            .font(.subheadline).foregroundColor(.white.opacity(0.8))
                        TextField("Code vom Freund einfügen", text: $importText)
                            .textFieldStyle(.roundedBorder)
                            .autocorrectionDisabled()
                        Button("Code laden") {
                            if let code = FriendCode.decode(importText),
                               game.loadFriendCode(code, speech: speech) {
                                showSetup = false
                            } else {
                                speech.say("Dieser Code ist leider nicht gültig. Kopiere den ganzen Code, auch den Anfang mit SCHACH1.")
                            }
                        }
                        .buttonStyle(.bordered)
                        .tint(Theme.accent)
                    }
                }

                Picker("Uhr", selection: $progress.clockMinutes) {
                    Text("Ohne Uhr").tag(0)
                    Text("3 Minuten").tag(3)
                    Text("5 Minuten").tag(5)
                    Text("10 Minuten").tag(10)
                }
                .pickerStyle(.segmented)

                Button {
                    startGame()
                } label: {
                    Text("Spiel starten")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
                .foregroundColor(.black)
            }
        }
    }

    private func startGame() {
        let white = selectedMode == .bot
            ? (playAsWhite ? "Benedict" : selectedBot.name)
            : friendWhiteName
        let black = selectedMode == .bot
            ? (playAsWhite ? selectedBot.name : "Benedict")
            : friendBlackName
        game.newGame(mode: selectedMode,
                     playerColor: playAsWhite ? .white : .black,
                     bot: selectedBot,
                     clockMinutes: progress.clockMinutes,
                     whiteName: white, blackName: black,
                     speech: speech)
        showSetup = false
    }

    private func playerBar(top: Bool) -> some View {
        let color: PieceColor = top ? game.orientation.opposite : game.orientation
        let name = color == .white ? game.whiteName : game.blackName
        let captured = game.state.capturedPieces(of: color.opposite)
        let balance = game.state.materialBalance
        let advantage = color == .white ? balance : -balance
        let seconds = color == .white ? game.whiteSeconds : game.blackSeconds
        return HStack(spacing: 8) {
            Circle()
                .fill(color == .white ? Color.white : Color.black)
                .frame(width: 16, height: 16)
                .overlay(Circle().stroke(Color.gray, lineWidth: 1))
            Text(name).font(.headline).foregroundColor(.white)
            if game.state.turn == color && !game.gameOver {
                Text("am Zug").font(.caption).foregroundColor(Theme.accent)
            }
            Spacer()
            Text(captured.map { $0.glyph }.joined())
                .foregroundColor(color == .white ? .gray : .white)
                .font(.system(size: 18))
            if advantage > 0 {
                Text("+\(advantage)").foregroundColor(Theme.accent).font(.subheadline.bold())
            }
            if seconds != nil {
                Text(GameViewModel.clockText(seconds))
                    .font(.headline.monospacedDigit())
                    .foregroundColor((seconds ?? 99) < 30 ? .red : .white)
            }
        }
    }

    private var controls: some View {
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                Button("💡 Tipp") { game.hint(speech: speech) }
                Button("↩️ Rückgängig") { game.undo(speech: speech) }
                Button("🔄 Brett drehen") { game.flipBoard() }
            }
            .buttonStyle(.bordered)
            .tint(Theme.accent)
            HStack(spacing: 10) {
                Button("½ Remis anbieten") { game.offerDraw(speech: speech, progress: progress) }
                Button("🏳️ Aufgeben") { game.resign(speech: speech, progress: progress) }
            }
            .buttonStyle(.bordered)
            .tint(.orange)
            if let offer = game.drawOfferText {
                Text(offer).foregroundColor(.white).font(.subheadline)
                if game.mode != .bot {
                    Button("Remis annehmen") { game.acceptDraw(speech: speech, progress: progress) }
                        .buttonStyle(.borderedProminent)
                        .tint(Theme.accent)
                }
            }
            if game.mode == .bot, game.movesUCI.count >= 4 {
                NavigationLink {
                    AnalysisView(movesUCI: game.movesUCI, playerColor: game.playerColor)
                } label: {
                    Text(game.gameOver ? "🔍 Partie analysieren" : "🔍 Partie bisher analysieren")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .tint(Theme.accent)
                .foregroundColor(.black)
            }
            Text(game.statusText)
                .foregroundColor(.white.opacity(0.85))
                .font(.subheadline)
                .multilineTextAlignment(.center)
        }
    }

    private var codeCard: some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                Text("Code für deinen Freund").font(.headline).foregroundColor(.white)
                Text("Nach deinem Zug: Code kopieren oder teilen und per Nachricht schicken.")
                    .font(.subheadline).foregroundColor(.white.opacity(0.8))
                if !game.exportedCode.isEmpty {
                    Text(game.exportedCode)
                        .font(.caption.monospaced())
                        .foregroundColor(.white)
                        .lineLimit(3)
                    HStack {
                        Button("Code kopieren") {
                            UIPasteboard.general.string = game.exportedCode
                            speech.say("Code kopiert. Füge ihn in eine Nachricht an deinen Freund ein.")
                        }
                        ShareLink(item: game.exportedCode) {
                            Text("Code teilen")
                        }
                    }
                    .buttonStyle(.bordered)
                    .tint(Theme.accent)
                } else {
                    Button("Code erstellen") {
                        _ = game.makeFriendCode(note: "Dein Zug!")
                    }
                    .buttonStyle(.bordered)
                    .tint(Theme.accent)
                }
            }
        }
    }

    private var moveList: some View {
        Card {
            VStack(alignment: .leading, spacing: 6) {
                Text("Züge").font(.headline).foregroundColor(.white)
                if game.sanList.isEmpty {
                    Text("Noch keine Züge.").foregroundColor(.white.opacity(0.7))
                } else {
                    let pairs = stride(from: 0, to: game.sanList.count, by: 2).map { i -> String in
                        let number = i / 2 + 1
                        let white = game.sanList[i]
                        let black = i + 1 < game.sanList.count ? game.sanList[i + 1] : ""
                        return "\(number). \(white) \(black)"
                    }
                    Text(pairs.joined(separator: "   "))
                        .foregroundColor(.white)
                        .font(.subheadline)
                }
            }
        }
    }
}
