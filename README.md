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

`flutter run -d web-server` provides a local interface preview. It uses browser storage. Mobile camera recognition and public recipe links use native services. On-device dictation depends on the device’s supported languages and downloaded speech models. Photo capture reads English recipe text on-device using Apple Vision on iOS and ML Kit on Android. The photo stays attached to the saved recipe.

In Add Recipe, **Dictate** and **Audio file** can transcribe English and Telugu on iOS and ARM Android devices. The first use of each speech model downloads about 190 MB. Auto-detect can use both models. Transcription runs offline once the required models are on the device. Choose Telugu for predominantly Telugu narration when you want Telugu script. Review the editable draft before saving. To import a recording someone sent, save it to Files or Downloads and choose it in **Audio file**. The original recording stays with the saved recipe under Voice memories. Audio files can be up to 12 MB and 15 minutes long.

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

### Local simulator review

Before opening a pull request that changes the mobile app, launch the branch on an iOS simulator or Android emulator and exercise the changed behavior. Run the device tests relevant to the change. Use seed or test data and review screenshots of the key states for any visible change.

```sh
flutter devices
flutter run -d <simulator-id>
```

Capture screenshots from another terminal with the command for your simulator or emulator. Give each state a descriptive filename.

```sh
mkdir -p build/pr-evidence
xcrun simctl io <ios-simulator-id> screenshot build/pr-evidence/ios-changed-state.png
adb -s <android-emulator-id> exec-out screencap -p > build/pr-evidence/android-changed-state.png
```

Record the device, OS, scenarios, and outcomes in the pull request and attach or link the reviewed screenshots.

## Review

See [the product vision](PRODUCT_VISION.md) and [the parallel implementation plan](IMPLEMENTATION_PLAN.md). The implementation plan records branch ownership, draft decisions, and remaining verification.
