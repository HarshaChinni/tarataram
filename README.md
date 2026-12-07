# tarataram · తరతరం

A private family cookbook in English and Telugu. Capture recipes, keep family voice memories, cook one step at a time, and carry useful reflections into the next cook.

## Run locally

Use Flutter 3.50.2 or a compatible release. The mobile targets are iOS 17 or later and Android API 26 or later.

```sh
flutter pub get
flutter devices
flutter run -d <device-id>
```

For an iPhone simulator, install Xcode and an iOS runtime, then open Simulator from Xcode or run `open -a Simulator`. For Android, start an emulator with a recent Google APIs system image or connect a phone.

`flutter run -d web-server` provides a local interface preview. It uses browser storage. Mobile camera recognition and public recipe links use native services. On-device dictation depends on the device’s supported languages and downloaded speech models. The bundled photo text recognizer reads English and other Latin-script text.

## Verify before opening a pull request

Start a dedicated Android emulator or iPhone simulator and use its exact ID from `flutter devices`. Flutter installs and removes the test app, so use a target without cookbook data you want to keep.

```sh
flutter devices
scripts/verify --device <device-id>
```

The command resolves locked dependencies, runs the analyzer and unit and widget tests, then runs the same device suite as CI. Run it on both platforms when changing shared mobile behavior if both targets are available.

GitHub Actions runs host checks and separate Android and iOS jobs when a pull request opens, reopens, or receives new commits, and on pushes to `main`. The device suite covers recipe capture, cooking, and reopening a saved reflection from disk. It also checks Telugu rendering, screen wake lock, native text recognition and audio playback, plus Android scrolling.

For a quick host-only check, use `scripts/verify --host-only`. With locked dependencies already installed, repeat just the device checks with `scripts/verify --device-only <device-id>`. Use a local JDK 21 for Android and make sure the full Xcode installation is selected for iOS.

Live recipe-site import, microphone permissions, and file handoff between phones are separate device checks before distribution.

## Review

See [the product vision](PRODUCT_VISION.md) and [the parallel implementation plan](IMPLEMENTATION_PLAN.md). The implementation plan records branch ownership, draft decisions, and remaining verification.
