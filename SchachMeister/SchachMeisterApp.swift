import SwiftUI

@main
struct SchachMeisterApp: App {
    @StateObject private var speech = SpeechManager()
    @StateObject private var progress = ProgressStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(speech)
                .environmentObject(progress)
        }
    }
}
