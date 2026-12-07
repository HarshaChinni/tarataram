# Working in tarataram

- Inspect the working tree, existing branches, and relevant project docs before planning; preserve unrelated work and existing history. Base new work on current `main` or its intended dependency.
- Plan around the user outcome and split independent themes into small, reviewable branches. Use separate worktrees for concurrent work and record dependencies between branches. Coordinate shared files and dependencies before they diverge.
- Keep the app local-first and bilingual (English and Telugu). Follow the existing patterns and consider child mode, accessibility, and device permissions where relevant.
- Validate changes proportionately. For Flutter changes, use the SDK version in `README.md`, run `flutter pub get --enforce-lockfile`, `flutter analyze`, and `flutter test`; run relevant device checks when the change needs them. Report checks not run and why.
- Commit related changes with clear messages. Before opening a pull request, inspect its diff against the intended base, resolve conflicts without discarding work, and use [the pull request template](.github/PULL_REQUEST_TEMPLATE.md) to explain why, what changed, impact, and actual validation.
- Open dependent pull requests in order and keep their bases current. When merging is requested, wait for GitHub CI to pass, resolve failures, and merge one at a time; verify the resulting `main` run. Respect repository protections and do not bypass failing checks. Do not claim device or deployment coverage from the unit and widget CI job.

## Simulator verification before opening a pull request

For mobile app changes, build and launch the branch locally on an iOS simulator or Android emulator. Walk through the changed behavior and run any relevant device tests. For visible changes, capture and inspect screenshots of the key states with seed or test data. In the pull request, record the device, OS, scenarios, and results, and attach or link the screenshots. Report any missing verification and why. See the [README](README.md#local-simulator-review) for commands.
