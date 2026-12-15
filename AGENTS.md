# Bannerfall contributor instructions

Read [Game design](docs/GAME_DESIGN.md) for intent and [Development](docs/DEVELOPMENT.md) for current scope, tests and known gaps. Check the actual checkout before relying on the handoff. John wants small, playable milestones and direct involvement in design decisions. When discussing plans, stay in planning mode until asked to implement.

## Workflow

- Work from the Bannerfall repository opened in the editor. Check `git status -sb`, branches and recent commits. Preserve unrelated edits. If the checkout has only the initial README, use the handoff bundle before implementing anything. Avoid a second independent implementation.
- Start feature work from `dev` on `feature/<topic>`. Commit coherent increments there, run applicable checks and merge into `dev` with a merge commit. Reserve `main` for finished versions via pull request. Keep unfinished work local unless asked to publish.
- Keep the current milestone focused on the five-town travel loop. The discarded HTML prototype is outside this project. Avoid speculative abstractions or unrelated systems.
- Use Godot 4, typed GDScript, tabs and named Input Map actions. Keep rules testable independently of rendering. Keep art replaceable without gameplay edits. Preserve the keyboard-only path through every screen.
- Update the development notes when behavior, tests or asset contracts change. Record newly agreed design decisions separately from suggestions. Keep original assets and verify distribution rights for third-party media. Never commit credentials or licensed local audio overrides.
- Run the checks in the development notes. Report which checks actually ran, which failed or remain unverified, and the current branch. A passing Python check alone cannot establish that Godot runs.
- Account for quicksave compatibility when changing gameplay state. Include a round-trip test for new persistent fields and update the save format version when existing snapshots become incompatible.
