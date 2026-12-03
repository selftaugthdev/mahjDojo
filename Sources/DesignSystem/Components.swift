import SwiftUI
import Domain

public struct MahjPrimaryButtonStyle: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(.white)
            .background(MahjColor.forest.opacity(configuration.isPressed ? 0.8 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

public struct MahjCard<Content: View>: View {
    private let content: Content
    public init(@ViewBuilder content: () -> Content) { self.content = content() }
    public var body: some View {
        content
            .padding(MahjSpacing.medium)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(MahjColor.surface)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.06), radius: 12, y: 4)
    }
}

public struct MahjongTileView: View {
    private let identity: TileIdentity
    private let selected: Bool
    public init(_ identity: TileIdentity, selected: Bool = false) {
        self.identity = identity
        self.selected = selected
    }
    public var body: some View {
        VStack(spacing: 2) {
            Text(symbol).font(.system(size: 28, weight: .semibold, design: .rounded))
            Text(shortLabel).font(.caption2.weight(.bold)).textCase(.uppercase)
        }
        .foregroundStyle(foreground)
        .frame(width: 58, height: 76)
        .background(Color.white)
        .overlay(RoundedRectangle(cornerRadius: 9).stroke(selected ? MahjColor.gold : MahjColor.sage, lineWidth: selected ? 4 : 1))
        .clipShape(RoundedRectangle(cornerRadius: 9))
        .shadow(color: .black.opacity(0.12), radius: 3, y: 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(identity.accessibilityName)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var symbol: String {
        switch identity {
        case let .suited(_, rank): "\(rank)"
        case let .wind(wind): String(wind.rawValue.prefix(1)).uppercased()
        case let .dragon(dragon): String(dragon.rawValue.prefix(1)).uppercased()
        case .flower: "✿"
        case .joker: "★"
        }
    }
    private var shortLabel: String {
        switch identity {
        case let .suited(suit, _): suit.rawValue
        case .wind: "wind"
        case .dragon: "dragon"
        case .flower: "flower"
        case .joker: "joker"
        }
    }
    private var foreground: Color {
        switch identity {
        case .suited(.dots, _): .blue
        case .suited(.bams, _), .dragon(.green): MahjColor.forest
        case .suited(.craks, _), .dragon(.red): .red
        default: MahjColor.charcoal
        }
    }
}

