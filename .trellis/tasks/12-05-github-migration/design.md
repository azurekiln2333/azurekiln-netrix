# Migration design

Preserve the existing working source and local commits before any migration changes. Use ci/github-migration for source preservation and CI/configuration changes, then require a successful pull request before merging main. GitHub is the canonical integration source; the destination checkout is populated only after main is verified.

Durable Trellis 0.6.17 records and Claude/Codex/Pi configuration are portable tracked source, including the user-requested .trellis/.developer. Runtime/session state, signing material, caches and build outputs remain excluded. Existing local signing configuration is preserved outside Git in the approved temporary directory. Signing follows qflistudio-next and qflistudio-release, with unsigned/debug cloud artifacts and production keys retained by the private release service.

Four Herdr Pi workers own distinct areas: cloud CI; portable agent rules and Trellis tracking; signing integration; read-only preservation/inventory. The coordinator alone stages, commits, pushes and merges. A DeepSeek watchdog monitors Herdr errors and session limits.

After merge, compare commit and tree IDs, tracked file content, untracked source inventory and GitHub refs across both checkouts. Preserve recoverable local-only state before declaring the old directory deletable. Existing worktrees are inventoried and never deleted.
