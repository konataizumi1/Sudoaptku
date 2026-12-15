# Sudoaptku development instructions

Preserve the user's global Codex instructions, RTK.md reference and native CLI hooks. When live automatic rewriting is unverified, prefix supported commands explicitly with `rtk` including Git, GitHub CLI and rg through Codex Desktop. Keep original arguments. Never double-prefix. Use `rtk bypass <command>` for unusable condensed output only. Never change sandbox access to collect RTK statistics.

## Product

Develop a reliable personal gift for an experienced Sudoku player. Prioritize correctness, real challenge, responsiveness, offline reliability and familiar controls. Continue implementation and verification beyond scaffolding or the first release while productive work remains. Preserve unrelated work. Keep architecture simple and pure Dart for the engine. Support Flutter on Android, iOS, Windows, Linux and web. Android and iOS are equally important, with Windows for local iteration.

Keep both Classic and Killer first-class. Require valid complete partitions, connected no-repeat cages and correct sums. Count solutions up to two, reject exhausted searches and ungraded puzzles, and use deterministic seeds. Grade Easy, Medium, Hard and Expert by actual deductions and effort. Never relabel a fallback as Expert. Improve logical coverage and calibrate with real feedback. Keep cancellation, bounded generation, duplicate avoidance, background execution and a verified local library.

Preserve touch, mouse, keyboard and foldable layouts, grayscale themes, clear notes and cage totals, optional assistance, hints, mistake settings, pause, restart, completion, history, versioned saves and local statistics. Use original assets. No ads, tracking, accounts, subscriptions, external gameplay services or unnecessary permissions. Inspect manifests and dependencies. Keep locally stored progress compatible.

## Graphify

Use the installed Graphify CLI and Codex skill. Run `python tool/graph.py` from the root after structural changes and before finishing. It runs local AST extraction, resolves project Dart imports and documentation references, then reclusters without an LLM. Keep graphify-out local and excluded alongside SDKs, caches, credentials and generated outputs. Update .graphifyignore as needed.

Start navigation with `graphify def Logic`, `graphify importers lib/engine/model.dart`, `graphify affected lib_engine_solver` or targeted `graphify query` and `graphify path` calls. Check important edges against source. Dart method resolution and native configuration coverage are incomplete. Read GRAPH_REPORT.md for extraction warnings.

## Verification and releases

Read PROGRESS.md, BUILD.md, TESTING.md and ARCHITECTURE.md first. Run diagnostics, fix tooling blockers where feasible and continue on other targets. Test invalid data, seeded generation, independent uniqueness, difficulty, notes, undo, state transitions, saves and responsive widgets. Run the separate stress suite on engine changes. Report real sample sizes, timings, failures and limitations. Keep README, CHANGELOG, progress, test, build and architecture notes accurate, with screenshots as the UI evolves.

The owner authorizes public development in konataizumi1/Sudoaptku, including creation if absent, commits, pushes, tags and GitHub releases. Check authenticated account, write access and associated no-reply identity. When authentication is missing, continue locally and explain what is needed. Never commit personal data, tokens, local settings, private signing material or build output. Never choose a project license, force-push or rewrite published history without explicit approval.

Make atomic commits for meaningful verified units, push regularly and before ending. Do not inflate history. Keep CI efficient with formatting, analysis, tests and relevant platform builds, including unsigned macOS iOS checks. Do not claim physical or signed iOS validation without evidence.

Release meaningful playable milestones only. v0.1 is the first playable release, v0.1.1 is for fixes, v0.2 and subsequent minor versions are for material improvements, v1.0 is stable. Keep tags, filenames, app versions and monotonically increasing platform build numbers aligned. Mark early builds as pre-releases. Before publication run tests and analysis, fix blockers, build, verify, update version and changelog, push the verified commit, tag and publish notes and working artifacts. Use Sudoaptku-vX-android.apk, Sudoaptku-vX-windows-x64.zip, Sudoaptku-vX-linux-x64.tar.gz and optionally Sudoaptku-vX-ios.ipa with the actual version. Keep Android signing consistent and external. Bundle complete desktop runtimes. Only ship a properly signed IPA with documented installation requirements.

Every release has a short Blue Lock-inspired codename. Ask the owner to choose it before publishing each future version. Record the version and codename in lib/release.dart and CHANGELOG.md. Use “Sudoaptku vX — Codename” as the GitHub release title and include the assigned codename in the description. Keep tags and filenames version-only.

Finish by updating PROGRESS.md, refreshing Graphify, committing and pushing, and releasing if warranted. Report exact commands, artifact paths, install and launch steps, builds, tests, known issues, remaining work, iOS status, graph artifacts and commit summary.
