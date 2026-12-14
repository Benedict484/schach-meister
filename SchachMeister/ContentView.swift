import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            PlayView()
                .tabItem { Label("Spielen", systemImage: "crown.fill") }
            TrainingView()
                .tabItem { Label("Training", systemImage: "target") }
            LessonsView()
                .tabItem { Label("Lernen", systemImage: "book.fill") }
            FriendsView()
                .tabItem { Label("Freunde", systemImage: "person.2.fill") }
            SettingsView()
                .tabItem { Label("Einstellungen", systemImage: "gearshape.fill") }
        }
        .tint(Theme.accent)
        .preferredColorScheme(.dark)
    }
}
