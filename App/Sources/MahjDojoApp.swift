import SwiftUI
import DesignSystem

@main
struct MahjDojoApp: App {
    var body: some Scene {
        WindowGroup {
            RootTabView()
                .tint(MahjColor.primary)
        }
    }
}

