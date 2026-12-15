import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView(selectedTab: $selectedTab)
                .tabItem { Label("Start", systemImage: "house.fill") }
                .tag(0)
            PuzzlesView()
                .tabItem { Label("Rätsel", systemImage: "puzzlepiece.fill") }
                .tag(1)
            LearnView()
                .tabItem { Label("Lernen", systemImage: "graduationcap.fill") }
                .tag(2)
            PlayView()
                .tabItem { Label("Spielen", systemImage: "crown.fill") }
                .tag(3)
            FriendsView()
                .tabItem { Label("Freunde", systemImage: "person.2.fill") }
                .tag(4)
        }
        .tint(Theme.accent)
        .preferredColorScheme(.dark)
    }
}
