# Working in tarataram

- Inspect the working tree, existing branches, and relevant project docs before planning; preserve unrelated work and existing history. Base new work on current `main` or its intended dependency.
- Plan around the user outcome and split independent themes into small, reviewable branches. Use separate worktrees for concurrent work and record dependencies between branches. Coordinate shared files and dependencies before they diverge.
- Keep the app local-first and bilingual (English and Telugu). Follow the existing patterns and consider child mode, accessibility, and device permissions where relevant.
- Validate changes proportionately. For Flutter changes, use the SDK version in `README.md`, run `flutter pub get --enforce-lockfile`, `flutter analyze`, and `flutter test`; run relevant device checks when the change needs them. Report checks not run and why.
- Commit related changes with clear messages. Before opening a pull request, inspect its diff against the intended base, resolve conflicts without discarding work, and use [the pull request template](.github/PULL_REQUEST_TEMPLATE.md) to explain why, what changed, impact, and actual validation.

## Keep pull request branches current

1. When opening a PR and again before merging it, run `git fetch origin` in the feature worktree and verify that `git merge-base --is-ancestor origin/main HEAD` succeeds for a PR targeting `main`. If it fails, merge `origin/main` into the feature branch. Open dependent PRs against their intended base in order. Once the dependency lands, retarget the PR to `main` and check it again.
2. Resolve conflicts in the feature branch. Coordinate with the subagents or contributors who own overlapping changes so the resolution preserves both intended behaviors. Review the full PR diff against the updated base, rerun the checks relevant to the affected areas, and push the result.
3. The person or agent coordinating delivery merges one PR at a time after GitHub CI passes for the latest PR commit. Fetch and check ancestry again immediately before merging. If the PR is behind, sync it and wait for fresh checks. Verify CI on the resulting `main` commit before proceeding to the next PR. Respect repository protections and report any device or deployment verification separately from unit and widget CI.

## Simulator verification before opening a pull request

For mobile app changes, build and launch the branch locally on an iOS simulator or Android emulator. Walk through the changed behavior and run any relevant device tests. For visible changes, capture and inspect screenshots of the key states with seed or test data. In the pull request, record the device, OS, scenarios, and results, and attach or link the screenshots. Report any missing verification and why. See the [README](README.md#local-simulator-review) for commands.
