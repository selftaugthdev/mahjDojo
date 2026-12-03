import SwiftUI
import Domain
import DesignSystem

struct RootTabView: View {
    var body: some View {
        TabView {
            NavigationStack { TodayView() }
                .tabItem { Label("Today", systemImage: "sun.max.fill") }
            PlaceholderFeatureView(title: "Learn", message: "Short, interactive lessons will build confidence one skill at a time.", symbol: "book.closed.fill")
                .tabItem { Label("Learn", systemImage: "book.closed.fill") }
            PlaceholderFeatureView(title: "Play", message: "Guided, assisted, and independent games arrive in later phases.", symbol: "gamecontroller.fill")
                .tabItem { Label("Play", systemImage: "gamecontroller.fill") }
            PlaceholderFeatureView(title: "Train", message: "Targeted practice will adapt to the skills you want to improve.", symbol: "target")
                .tabItem { Label("Train", systemImage: "target") }
            PlaceholderFeatureView(title: "Profile", message: "Your transparent skill profile and settings will live here.", symbol: "person.crop.circle")
                .tabItem { Label("Profile", systemImage: "person.crop.circle") }
        }
    }
}

private struct TodayView: View {
    private let sampleTiles: [TileIdentity] = [.suited(.bams, rank: 1), .suited(.dots, rank: 5), .dragon(.red), .flower(index: 1), .joker]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: MahjSpacing.large) {
                VStack(alignment: .leading, spacing: MahjSpacing.small) {
                    Text("Learn. Play. Master.").font(.largeTitle.bold()).foregroundStyle(MahjColor.primary)
                    Text("Your journey to Mahjong mastery starts here.")
                        .font(.title3).foregroundStyle(MahjColor.secondaryText)
                }
                MahjCard {
                    Text("Phase 0 foundation").font(.headline)
                    Text("The learning experience is being built on a verified, deterministic game foundation.")
                        .foregroundStyle(MahjColor.secondaryText)
                }
                ScrollView(.horizontal) {
                    HStack(spacing: MahjSpacing.small) {
                        ForEach(Array(sampleTiles.enumerated()), id: \.offset) { _, tile in MahjongTileView(tile) }
                    }.padding(.vertical, 4)
                }
                Button("Start with the tiles") {}
                    .buttonStyle(MahjPrimaryButtonStyle())
                    .disabled(true)
                    .accessibilityHint("Available after the first curriculum slice is implemented")
                Text("Coming in Phase 1: a real first learning success—not a demo button.")
                    .font(.footnote).foregroundStyle(MahjColor.secondaryText)
            }
            .padding(MahjSpacing.medium)
        }
        .background(MahjColor.background.ignoresSafeArea())
        .navigationTitle("Today")
    }
}

private struct PlaceholderFeatureView: View {
    let title: String
    let message: String
    let symbol: String
    var body: some View {
        NavigationStack {
            ContentUnavailableView(title, systemImage: symbol, description: Text(message))
                .navigationTitle(title)
                .background(MahjColor.background)
        }
    }
}

