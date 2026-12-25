# Sudoaptku

A quiet, offline Sudoku game for people who like difficult puzzles. Play **Classic** or **Killer** Sudoku with a shared Flutter interface on phones, tablets and desktops. No ads, accounts, analytics or subscriptions.

[Play Sudoaptku](https://konataizumi1.github.io/Sudoaptku/) · [Download the latest builds](https://github.com/konataizumi1/Sudoaptku/releases) · [Build from source](BUILD.md) · [Development status](PROGRESS.md)

## Install on iPhone

1. Open [Sudoaptku](https://konataizumi1.github.io/Sudoaptku/) in Safari or scan the [QR code](docs/install.png).
2. Tap **Share → Add to Home Screen**. Enable **Open as Web App** if offered and tap **Add**.
3. Launch the new icon while connected. In **Settings → Offline play & backups**, wait for **Ready offline**. Start playing from the icon so your progress stays in the installed app.

Once ready, you can close and reopen the game, start puzzles and save progress without a connection. Go online to receive updates. Close all game windows and reopen to use a downloaded update. Safari and the installed app may have separate saves.

[See the offline status and backup controls](docs/offline.png). Choose **Download backup** to save a JSON copy to Files. To restore it, tap **Choose backup file**, select your copy and confirm replacement of your game, history, preferences and statistics. Keep a backup before removing the app, changing devices or clearing website data. The system can also reclaim browser storage. If offline data disappears, open the game online again.

## Themes

Open **Settings → Themes** to choose Original, Dark, Lavender, Pastel pink, Sage green, Ocean blue, Warm paper, Midnight blue or Rose. Select **Background** or **Accent** to use a swatch, drag on the wheel, adjust brightness or enter six hexadecimal digits. The preview shows the board and number keys. The board uses your exact background and selection colors. Text, icons and secondary highlights adapt for contrast. A border marks low-contrast selections.

**Save** applies both colors locally. Close with **×** to discard changes. **Reset** previews the original light monochrome palette. Save to confirm.

[View the Bachi theme editor](docs/themes.png)

## Play

Choose **New game**, a mode and a difficulty from Easy through Expert. In Killer, the digits inside a dashed cage add up to its corner number and cannot repeat. **Sums** shows the remaining combinations for the selected cage.

- Select a cell and tap a digit. The smaller number on each button counts remaining copies.
- Toggle **Notes** for pencil marks. **Fill notes** in the game menu replaces them with valid candidates. Undo restores the previous marks.
- Wrong entries have an underline and corner marker. Red is the default warning color. Themes close to red use a contrasting hue. Three mistakes end the game. Undo and erase never refund mistakes. Notes are free. In Settings choose Unlimited or turn off **Check against solution**. **Mark conflicts** independently highlights rule violations.
- On a keyboard use arrows, digits, Delete or Backspace, N for notes and P to pause. Ctrl or Command with Z undoes an edit. Add Shift to redo, or use Ctrl+Y.

Progress, history, time and statistics stay on the device. Starting a new puzzle replaces the current one. Clearing application or browser data removes saves.

![Classic Sudoku on Windows](docs/classic.jpg)

![Expert Killer Sudoku on Windows](docs/killer.jpg)

## Install

| Platform | Instructions |
| --- | --- |
| Android | Open the signed APK from Releases. Install updates over the existing app to preserve progress. |
| Windows x64 | Extract the whole ZIP, then run `sudoaptku.exe` beside its data folder and DLLs. |
| Linux x64 | Extract the tarball and run `./sudoaptku` from the extracted directory. Requires a GTK 3 desktop. |
| Web | [Play online](https://konataizumi1.github.io/Sudoaptku/) or extract the web ZIP and serve the directory over localhost or HTTPS. After the first successful load and cache installation the game can reload offline. |
| iOS | [Install from Safari](#install-on-iphone) without signing. For native development, the macOS workflow compiles an unsigned device app. [Signing and device setup](BUILD.md#ios) require Xcode and Apple provisioning. No IPA is provided. |

## Development

The v0.2.1 pre-release starts with 128 puzzles generated locally from seeds, 16 per mode and difficulty. All are independently verified and reproducible. The offline generator keeps creating new puzzles in every category. It replenishes the reserve only when fewer than two unused puzzles remain, or three on Expert. Every accepted puzzle has one solution and a complete supported logical solving path. Difficulty is an estimate based on that path. Experienced-player calibration is ongoing.

Use Flutter 3.50.3. Run `flutter pub get`, then `flutter run -d windows`, `flutter run -d linux`, or `flutter run` with a connected phone. See [testing](TESTING.md), [architecture](ARCHITECTURE.md) and [changes](CHANGELOG.md).

Roboto is distributed with its [upstream license](assets/fonts/roboto_license.txt).
