import Domain
import GameEngine
import HandEvaluation

/// Production validator for the original MahjDojo practice dataset.
/// It is intentionally not an NMJL annual-card implementation.
public struct EducationalWinningHandValidator: WinningHandValidating, Sendable {
    public let evaluator: HandEvaluator
    public init(patterns: [HandPattern] = EducationalPracticePatternProvider.patterns) throws {
        self.evaluator = try HandEvaluator(patterns: patterns)
    }

    public func patternIDForMahjong(seat: PlayerSeat, claimedTile: TileInstance?, in state: GameSnapshot) -> String? {
        guard let hand = state.hands[seat] else { return nil }
        let input = EvaluatableHand(concealedTiles: hand.concealedTiles, exposedGroups: hand.exposedGroups, claimedTile: claimedTile)
        return evaluator.evaluate(input).sorted { $0.patternID < $1.patternID }.first?.patternID
    }
}
