# Sudoaptku · 2026-12-25

## Current state

[The installable web game](https://konataizumi1.github.io/Sudoaptku/) is hosted on GitHub Pages with a [verified QR code](docs/install.png). The [deployment](https://github.com/konataizumi1/Sudoaptku/actions/runs/51845701711) uses the [checked build](https://github.com/konataizumi1/Sudoaptku/actions/runs/51845469330) at fc44335. All 20 tests, formatting and analysis passed. The first [web integration build](https://github.com/konataizumi1/Sudoaptku/actions/runs/51844681761) passed all five platforms including unsigned iOS. The follow-up fixes missing arrow glyphs in the web instructions and extends browser testing. No new release tag or replacement of Bachi downloads.

Verified 32 cached files in WebKit. Edge and WebKit generated Classic and Killer puzzles with network access disabled, saved a note and reloaded offline. Edge also retained progress across a full browser restart and deployment, exported a backup, rejected invalid input and restored the original position, history and preferences offline. WebKit mobile emulation passed touch and rotation. No physical iPhone test or signed IPA. Storage persistence requests are best effort. Use Settings to download a backup before clearing data. See [testing](TESTING.md) and [deployment](BUILD.md#github-pages).

## Bachi release

v0.2.1 Bachi (0.2.1+4) separates slider and tab fills from text contrast, adapts warning hues and adds the Settings footer. The theme preview includes a mistake. No save format, engine, mistake counting or signing changes.

[Bachi CI](https://github.com/konataizumi1/Sudoaptku/actions/runs/49632512911) at 6c0c26e passed formatting, analysis, all 20 tests and five builds including unsigned iOS. All 40 resting Edge color samples matched (see TESTING.md). The signed APK passed certificate and alignment checks. An ADB upgrade from build 3 to 4 preserved a custom theme and active Killer game. The phone's saved accent matched the swatch, preview, slider and selected game cell after upgrading. The version and codename appeared at the bottom of Settings. The desktop archives include the expected executables, runtimes and assets. Native desktop launch, signed IPA and physical iOS testing remain unverified. Files and SHA256SUMS.txt are in dist/v0.2.1.

Earlier fix [bc9927f](https://github.com/konataizumi1/Sudoaptku/actions/runs/49625620196) separates primary fills from accessible foreground colors. CI formatting, analysis, Flutter tests and web packaging passed. Edge screenshot pixels measured #F632E0 in both preview and gameplay on #FFFFFF. No save format change.

v0.2 (0.2.0+3) adds Settings → Themes, independent RGB preferences and a live sample using the board painter. Local Dart analysis and all seven gameplay tests passed. No changes to the engine, reserve, application ID or signing configuration.

[CI on 2eafa68](https://github.com/konataizumi1/Sudoaptku/actions/runs/49618094280) passed formatting, analysis, 19 tests and all five builds including unsigned iOS. The [first run](https://github.com/konataizumi1/Sudoaptku/actions/runs/49616909148) supplied the verified web and desktop archives. Android SDK manager failed unpacking the NDK and the queued iOS job was cancelled on retry. The successful retry supplied the unsigned APK. After local signing, apksigner matched v0.1 and zipalign passed. ADB install -r upgraded build 2 to build 3 on the connected Fold. The dark Killer Expert game retained its selection and pencil mark. A wheel drag and custom background survived force-stop and cold launch. Dark was restored.

Edge verified mouse selection and offline reload on Classic. Desktop runtime and asset lists were checked. No v0.2 native desktop launch, signed IPA or physical iOS test. Packages and SHA256SUMS.txt are in dist/v0.2.

## v0.1 baseline

v0.1 (0.1.0+2) is the initial playable pre-release. Public development uses [konataizumi1/Sudoaptku](https://github.com/konataizumi1/Sudoaptku) on main. Keep the existing application ID and Android signing identity. No project license has been selected.

Classic and Killer support four logical difficulty grades. The app includes 128 procedurally generated and independently verified puzzles. The library is a starting cache. Ongoing generation uses native isolates or a web worker, rejects ungraded and non-unique boards and persists a small reserve. The independent solver, benchmark methodology, all eight distributions and reproducible commands are in [TESTING.md](TESTING.md).

Implemented controls include touch, keyboard, mouse, eraser, notes, automatic cleanup, fill notes, undo and redo, cage combinations, logical hints, optional assistance, mistake limits, pause, restart, completion and statistics. The versioned save retains one game, two copies of its state and up to 150 edits. Screenshots in docs show the Windows debug app.

## Verification and builds

- Build 2 adds red error digits and non-color markers, immediate solution checks and a visible three-mistake counter. Pre-release saves using the old disabled and unlimited default switch once to the new defaults. Opt-outs saved with build 2 persist. A compact landscape overflow in the first test run was fixed by stacking the count under difficulty.
- Build 1 was tested on Windows and the Fold. Build 2 uses GitHub Actions for compilation because local Windows Application Control also blocked Dart's AOT runtime. The same external Android key signs the CI-produced APK locally.
- [Build 2 verification](https://github.com/konataizumi1/Sudoaptku/actions/runs/49480559635) at e69201b passed formatting, analysis, all 17 tests and Android, Windows, Linux, web and unsigned iOS compilation. The Android certificate matched build 1 and alignment passed. Edge verified saved notes, offline reload, worker generation, red errors, duplicate prevention and game over. Both desktop archives contain the expected runtimes and assets. Application Control blocked launching the unsigned Windows release here. Linux launch and build 2 device testing remain unverified. The four distributions and SHA256SUMS.txt are in dist/v0.1.

- Flutter 3.50.3 stable, Dart 3.14.3, Java 21 and Android SDK on Windows 11. The local Flutter SDK is ignored in .tools. Gradle uses an isolated cache there. Microsoft C++ Build Tools 2022 and the Windows SDK were installed.
- The earlier 13 pure Dart tests passed locally. Build 2 passed all seven targeted gameplay tests locally. The independent stress run counted 2,000 accepted puzzles with zero failures and no budget skips. An additional 800-puzzle latency run informed the reserve sizes. The bank reproduction test checks every shipped entry against its seed.
- Android release signing and package verification passed. The manifest contains only the app-scoped receiver permission. On a Galaxy Z Fold5 a pencil mark and elapsed time survived a force-stop and cold start. Undo restored the previous position. Updating to the build 1 APK with ADB preserved the puzzle, timer and redo history. The release key is external to Git. See [BUILD.md](BUILD.md).
- Windows debug compiled and ran locally. Both game modes were inspected. Application Control blocks the native Flutter test runner and Windows release gen_snapshot on this host. Windows release builds run in GitHub Actions. Local Flutter browser tests timed out during initialization. Linux CI runs the widget suite.
- A release web build passed the Edge offline smoke test including notes, reload, pause, generator worker and local-only resources. Additional browser checks finished Classic Expert and Killer Expert by keyboard with statistics saved. Simulating an exhausted bank offline filled all 18 slots, restored them on reload and left the seed cursor idle.
- [Initial CI](https://github.com/konataizumi1/Sudoaptku/actions/runs/49370493529) built all targets, including unsigned Runner.app with Xcode on macOS. No signed IPA, macOS local build or physical iOS test. The next verification caught a 247-pixel board on a 568 × 320 screen. Reduced vertical margins fixed this without weakening the assertion. A later Windows CMake install failure was addressed by packaging MSVC libraries after compilation.
- [Build 1 verification](https://github.com/konataizumi1/Sudoaptku/actions/runs/49374614948/job/151956388750) passed formatting on 26 files, static analysis, all 15 tests, web compilation and offline packaging.

## Remaining work

- Calibrate grades with experienced players. The solver uses a specific deduction order. Some valid harder puzzles are deliberately rejected. Hints explain a forced placement but do not step through every intermediate elimination.
- Check low-end Android performance, folded-to-unfolded transitions, large accessibility text, physical iOS devices and desktop Linux usability. The desktop packages need broader clean-machine testing.
- Freshness is local to the save. All consumed bundled solutions stay excluded. Generated solution matching retains the last 4,096. Under unusually rapid restarts a player can exhaust the reserve and see a cancellable generation wait. Clearing site or application storage removes progress.
- Graphify 0.9.129 runs locally with no model calls. Use `python tool/graph.py` to refresh graphify-out/graph.json, graph.html and GRAPH_REPORT.md. Dart imports and architecture references are added explicitly. Some platform configuration and Linux C header symbols are missing from automatic extraction. Confirm findings with source.

## Resume in PowerShell

```powershell
$env:PATH = "$PWD\.tools\flutter\bin;$env:PATH"
$env:ANDROID_HOME = "$HOME\AppData\Local\Android\Sdk"
$env:GRADLE_USER_HOME = "$PWD\.tools\gradle"
rtk git status --short
flutter pub get
dart analyze lib test tool
dart test test/engine_test.dart test/game_test.dart test/catalog_test.dart test/reserve_test.dart -r expanded
.\tool\desktop.ps1
```

For production build and sideloading commands see [BUILD.md](BUILD.md). If environment tokens shadow a working GitHub CLI login, remove GH_TOKEN and GITHUB_TOKEN only from the current shell and check `gh auth status`. Before shipping a later version, increment the build number, change filenames in the packaging scripts and workflow, and follow AGENTS.md.
