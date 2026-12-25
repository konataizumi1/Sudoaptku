# Building Sudoaptku

Flutter 3.50.3 stable includes Dart 3.14.3. The app version is 0.2.1+4 for tag v0.2.1 (Bachi). Keep lib/release.dart in sync with pubspec.yaml. The settings test checks the version. The repository excludes local SDKs, build folders, IDE state and signing files.

## Windows development

In PowerShell at the repository root, use a Flutter installation on PATH or the existing local SDK.

```powershell
$env:PATH = "$PWD\.tools\flutter\bin;$env:PATH"
$env:ANDROID_HOME = "$HOME\AppData\Local\Android\Sdk"
$env:GRADLE_USER_HOME = "$PWD\.tools\gradle"
flutter doctor -v
flutter pub get
.\tool\desktop.ps1
```

The desktop script creates plugin directory junctions on Windows hosts without Developer Mode. Use `-Build` for a release build. Install the Visual Studio 2022 C++ desktop workload, CMake and Windows SDK. For local debug compilation use `flutter build windows --debug --no-pub`. Launch `.\build\windows\x64\runner\Debug\sudoaptku.exe`. After release compilation use `.\tool\package-windows.ps1` to include the x64 MSVC runtime, verify required files and zip the Release folder. The initial machine blocks Flutter's Windows release compiler and native test runner under Application Control. Use the CI release ZIP in that environment.

## Android

Use JDK 21, Android SDK with platform 36, platform tools, accepted applicable SDK licenses and the Gradle wrapper. Use `flutter devices` and `flutter run -d DEVICE_ID` for development on a device without the release install. Debug and release signing identities differ.

Run `.\tool\android.ps1` on the signing machine after the setup above. It verifies and copies the signed APK to `dist/Sudoaptku-v0.2.1-android.apk`. Install via `adb install -r dist/Sudoaptku-v0.2.1-android.apk`. The release certificate SHA-256 is `345cd69b853bab59af263f5f1294e40602bf4a0a92b0ad22fa56cc0b9ca74670`.

Keep the original PKCS#12 key under `~/.android/sudoaptku/`. The password file is protected by Windows DPAPI for the signing user. Back up the key and its password separately in secure storage before migrating machines. Copying the DPAPI file alone is insufficient. Never regenerate the production identity. The script's Initialize switch is only for establishing a new identity. Other signing environments use SUDOAPTKU_STORE and SUDOAPTKU_PASSWORD supplied privately. CI builds unsigned Android packages solely for compilation checks.

## Linux and web

On Debian install Git, curl, unzip, xz-utils, zip and libglu1-mesa. Install the Linux Flutter 3.50.3 SDK in a user-writable directory and add its bin directory to PATH. Clone the repository, run `flutter doctor -v` and use `flutter run -d linux` after installing the dependencies below. Keep the signing key on the signing machine.

On Debian or Ubuntu install clang, cmake, ninja-build, pkg-config, libgtk-3-dev and liblzma-dev. Run `flutter pub get`, then `flutter build linux --release`. Keep the entire `build/linux/x64/release/bundle` directory together. Run its `sudoaptku` executable.

```sh
flutter build web --release --no-web-resources-cdn
dart tool/web.dart
python -m http.server 8080 --bind 127.0.0.1 --directory build/web
```

Open [localhost](http://127.0.0.1:8080/). The second step compiles the separate generator worker and creates the offline asset list. Serve the full folder at the origin root. A first successful load over localhost or HTTPS is required. Browser storage eviction may remove cached assets or progress. A plain Flutter development server uses the puzzle bank without the packaged worker.

## GitHub Pages

The live URL is [https://konataizumi1.github.io/Sudoaptku/](https://konataizumi1.github.io/Sudoaptku/). GitHub Pages serves static files from Actions. The deployment environment accepts main and version tags. Publish future releases with the complete web ZIP and SHA256SUMS.txt attached before publication. The Pages workflow verifies the downloaded archive, adjusts the base path in its staging copy, then deploys it. Keep the ZIP rooted at index.html.

For a manual deployment use `gh workflow run pages.yml --ref main -f run_id=RUN_ID` with the Check and build push run for the current main commit after its verify job succeeds. No developer machine needs to remain online. A new web build replaces the cache when the last window using the previous version closes.

## iOS

The macOS runner executes `flutter build ios --release --no-codesign` for a device architecture. An unsigned Runner.app cannot be sideloaded directly. On a Mac with Xcode, run `flutter pub get`, open `ios/Runner.xcworkspace`, set the Runner team and verify the bundle ID and signing profile. Pair and trust the iPhone, enable Developer Mode if required, and run from Xcode or `flutter run -d DEVICE_ID` for development.

For distribution, archive with Xcode or run `flutter build ipa --release`. Export the archive through Organizer using a permitted development, Ad Hoc or App Store Connect distribution method. For registered-device distribution include the recipient's device in the provisioning profile. Install a compatible signed IPA through Xcode Devices and Simulators or Apple Configurator. For TestFlight use App Store Connect and invite the tester. Profiles expire. Keep certificates, provisioning and private keys outside version control. Physical iOS validation and signed distribution remain outstanding.
