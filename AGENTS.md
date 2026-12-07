# Working in tarataram

- Inspect the working tree, existing branches, and relevant project docs before planning; preserve unrelated work and existing history. Base new work on current `main` or its intended dependency.
- Plan around the user outcome and split independent themes into small, reviewable branches. Use separate worktrees for concurrent work and record dependencies between branches. Coordinate shared files and dependencies before they diverge.
- Keep the app local-first and bilingual (English and Telugu). Follow the existing patterns and consider child mode, accessibility, and device permissions where relevant.
- Before opening or updating a Flutter pull request, use the SDK version in `README.md` and run [local verification](README.md#verify-before-opening-a-pull-request) with a dedicated mobile test target. Report checks not run and why.
- Commit related changes with clear messages. Before opening a pull request, inspect its diff against the intended base, resolve conflicts without discarding work, and use [the pull request template](.github/PULL_REQUEST_TEMPLATE.md) to explain why, what changed, impact, and actual validation.
- Open dependent pull requests in order and keep their bases current. When merging is requested, wait for GitHub CI to pass, resolve failures, and merge one at a time; verify the resulting `main` run. Respect repository protections and do not bypass failing checks. Do not claim device or deployment coverage from the unit and widget CI job.
