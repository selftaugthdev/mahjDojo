# Hand Evaluation Benchmarks

Environment: Xcode 26.0 (build 17A324), Swift 6 package tests, Apple Silicon host under the managed development environment. The host model query was unavailable in the sandbox, so no hardware model is claimed.

The XCTest benchmark evaluates the three-pattern educational dataset against a complete 14-tile dots hand for ten measured iterations. The observed wall-clock average was **0.007 seconds** per exact evaluation; individual samples ranged from approximately 0.0060 to 0.0112 seconds in the final recorded run. Partial ranking is more expensive because it enumerates undersized subsets; it completed successfully in the focused suite but is not presented as a production latency budget.

This is an initial correctness baseline, not a release performance guarantee. Future benchmarks must include larger synthetic datasets, mixed exposures, partial hands, memory, and percentile reporting on supported devices before adding memoization.
