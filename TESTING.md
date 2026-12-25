# Verification

## Installed web game

With playwright-core available on NODE_PATH, set GAME_URL to https://konataizumi1.github.io/Sudoaptku/ and run `node tool/web_smoke.cjs`. Set BROWSER to webkit to repeat with a locally installed Playwright WebKit browser. Use a disposable profile. After Ready offline, the script disconnects before generating Classic and Killer, saves a note and reloads without network access.

For a cold launch, quit the whole browser. Disable the network before reopening the same profile at the install URL. Check the note and undo stack. Test backup download, invalid file rejection, restore confirmation and a second offline reload. Across deployments, verify the new worker waits for existing game windows to close and that the new cache still reads the same saved game.

On iPhone add the Safari page to the Home Screen, launch the icon online, wait for Ready offline under Settings and repeat after closing the app and enabling airplane mode. Check safe areas, orientation changes and saving a backup in Files. Desktop WebKit simulations do not cover the installed iOS container.

## Game checks

For the accent regression, enter #F632E0 on #FFFFFF. The widget test checks both painters for that exact fill and verifies the restored pair. Test equal background and accent colors for visible selection borders. Compare solid interior pixels of the preview, slider, active Notes control and game selection after saving. Check error markers on red and monochrome palettes and verify the version and codename under statistics.

Bachi was sampled in Edge at 390 × 844 on white with #F632E0, #FF0000, #00E58A, #658391 and #D5B3AC. For each accent compare the swatch, preview selection, selected Accent tab, slider track and thumb, active switch, selected game cell and active Notes button. Move the pointer off controls and wait for interaction feedback to settle. All 40 interior RGB samples matched. Before the patch the slider showed #C528B3 for #F632E0. Material hover feedback temporarily changed the Notes surface to #EC30D7 and restored #F632E0 on pointer exit.

Run the following from the repository root with Flutter and Dart on PATH.

```sh
flutter pub get
dart format --output=none --set-exit-if-changed lib test tool
flutter analyze --no-pub
flutter test --no-pub
```

The Windows host used for v0.1 blocks flutter_tester.exe. The Linux CI job runs the complete Flutter suite. To run just the 15 pure Dart tests locally use `dart test test/engine_test.dart test/game_test.dart test/catalog_test.dart test/reserve_test.dart -r expanded`. `test/themes_test.dart` checks preset and extreme contrast, v0.1 migration, responsive preview, wheel input, hex colors, cancellation and save restoration. The two gameplay widget tests exercise each mode over portrait, landscape, foldable, tablet and desktop sizes, keyboard input, undo, pause, resume and game selection. Keep the 568 × 320 case in particular.

## Generation latency and reserve sizing

Run `dart tool/benchmark.dart 100`. The following results were measured on Windows x64 with Dart 3.14.3 in JIT mode. Each row covers 100 new puzzles, 800 in 18.458 seconds overall. The stopwatch includes isolate startup, unsuccessful attempts, grading, uniqueness and duplicate checks. It excludes disk writes, UI and intentional background delays. Median averages the middle two samples. P95 uses nearest rank. The maximum is the worst observed sample, not a time bound. Phone and browser times can differ.

| Mode | Level | Mean ms | Median ms | P95 ms | Max ms |
| --- | --- | ---: | ---: | ---: | ---: |
| Classic | Easy | 1.72 | 1.04 | 2.88 | 48.00 |
| Classic | Medium | 4.61 | 3.54 | 11.10 | 31.05 |
| Classic | Hard | 12.00 | 8.88 | 30.65 | 54.90 |
| Classic | Expert | 95.56 | 57.90 | 290.40 | 447.69 |
| Killer | Easy | 9.07 | 5.52 | 23.45 | 112.74 |
| Killer | Medium | 5.27 | 3.57 | 14.97 | 34.50 |
| Killer | Hard | 21.00 | 17.03 | 46.56 | 114.41 |
| Killer | Expert | 35.23 | 26.15 | 85.66 | 213.31 |

Both Expert cases had the highest tail latency in their mode. They keep three verified puzzles ready. The six other cases had P95 below 50 ms, so two give a spare even on a quick second start. Unused bundled entries count toward these targets. A full library therefore schedules no background searches. The generation test consumes all 128 entries, verifies 18 replacements survive restoration and requests one more in each category for 154 distinct boards total.

## Generator validation

- `dart tool/sample.dart 200` samples solving effort and technique ranks.
- `dart tool/catalog.dart 16 assets/puzzles.json` regenerates the shipping library. All 128 puzzles are independently counted. Review the diff before committing.
- `dart tool/catalog.dart 250` generates 2,000 puzzles with production verification and samples ten independent counts per bucket.
- `dart tool/catalog.dart 250 build/validation.json` independently counts all 2,000 and writes a disposable bank. The alternate search in `test/verify.dart` uses its own unit indexing, subset enumeration and backtracking. It shares only the puzzle data model with production.

### 2026-12-14 · Flutter 3.50.3 / Dart 3.14.3 on Windows x64

The full independent run accepted 250 distinct solutions per row, with zero validation failures and zero budget skips in 52.220 seconds. Attempts include other grades and stalled logical paths intentionally discarded. These are deterministic seeds. Repeated runs overlap.

| Mode | Level | Attempts | Accepted | Milliseconds |
| --- | --- | ---: | ---: | ---: |
| Classic | Easy | 250 | 250 | 397 |
| Classic | Medium | 966 | 250 | 1,448 |
| Classic | Hard | 1,681 | 250 | 3,579 |
| Classic | Expert | 12,184 | 250 | 24,261 |
| Killer | Easy | 2,637 | 250 | 1,965 |
| Killer | Medium | 1,581 | 250 | 1,523 |
| Killer | Hard | 4,135 | 250 | 7,062 |
| Killer | Expert | 5,185 | 250 | 11,980 |

A separate run with 80 independent checks took 87.326 seconds under concurrent installation and compilation. Speed varies with machine load. The shipping library took 4.922 seconds to generate with 128 independent checks. No rejected puzzle is silently downgraded or substituted across grades.

## Manual and browser checks

On Android install with `adb install -r dist/Sudoaptku-v0.2.1-android.apk`. Enter notes, close and relaunch the game, confirm the marks remain and undo them. Exercise a nonrectangular Killer cage, Sums, Note mode, automatic cleanup, mistake limits and dark mode. Compare folded and unfolded views. On desktop check mouse, arrows, numeric keypad, Delete, Backspace, N, P, Ctrl+Z and Ctrl+Shift+Z. Verify completion is recorded once after relaunch.

After packaging web as described in BUILD.md, use Edge and Node with playwright-core available. These are optional test dependencies only.

```powershell
npm install --prefix .tools/webtest --ignore-scripts --no-audit --no-fund playwright-core
$env:NODE_PATH = "$PWD\.tools\webtest\node_modules"
node tool/web_smoke.cjs
```

The test serves only build/web on a loopback port. It checks generated worker output, a pencil mark, offline reload, persisted state, pause input and absence of external requests. The packaged build passed in Edge. The separate Flutter browser test harness stalled during startup on this PC. Use the Linux runner for widget tests.
