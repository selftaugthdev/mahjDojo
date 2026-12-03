# Bot Engine

Bots are deterministic decision policies over `PlayerViewState`, never full `GameSnapshot`. Given ruleset version, visible state, difficulty, and bot seed, a bot returns a legal action plus optional structured rationale.

- Beginner uses weighted legal heuristics and bounded seeded imperfection.
- Intermediate scores several practice patterns, flexibility, and visible availability.
- Advanced adds phase-aware probability, exposure-based defensive risk, and strategy switching.

All levels must pass legality validation. Async computation uses immutable snapshots and cancellation; the engine commits only if the state revision still matches. Simulation tests instrument every information access, validate legal output, termination, reproducibility, and performance. No LLM is used for routine decisions.

Not implemented in Phase 0.

