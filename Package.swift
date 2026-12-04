// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "MahjDojoKit",
    platforms: [.iOS(.v18), .macOS(.v15)],
    products: [
        .library(name: "Core", targets: ["Core"]),
        .library(name: "Domain", targets: ["Domain"]),
        .library(name: "GameEngine", targets: ["GameEngine"]),
        .library(name: "HandEvaluation", targets: ["HandEvaluation"]),
        .library(name: "Rulesets", targets: ["Rulesets"]),
        .library(name: "DesignSystem", targets: ["DesignSystem"]),
    ],
    targets: [
        .target(name: "Core"),
        .target(name: "Domain", dependencies: ["Core"]),
        .target(name: "GameEngine", dependencies: ["Core", "Domain"]),
        .target(name: "HandEvaluation", dependencies: ["Core", "Domain"]),
        .target(name: "Rulesets", dependencies: ["Core", "Domain", "GameEngine", "HandEvaluation"]),
        .target(name: "DesignSystem", dependencies: ["Domain"]),
        .testTarget(name: "CoreTests", dependencies: ["Core"]),
        .testTarget(name: "DomainTests", dependencies: ["Domain"]),
        .testTarget(name: "GameEngineTests", dependencies: ["GameEngine", "Domain"]),
        .testTarget(name: "HandEvaluationTests", dependencies: ["HandEvaluation", "Domain", "Rulesets", "GameEngine"], resources: [.process("Fixtures")]),
        .testTarget(name: "RulesetsTests", dependencies: ["Rulesets", "Domain"], resources: [.process("Fixtures")]),
    ]
)
