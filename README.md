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

## Verify

```sh
flutter analyze
flutter test
flutter test integration_test/device_smoke_test.dart -d <device-id>
```

The device suite opens the Telugu cookbook, verifies the screen stays awake while cooking, runs the bundled text recognizer on a generated recipe image, and plays a WAV voice-memory fixture. File handoff between phones and microphone permissions merit device checks before distribution.

## Review

See [the product vision](PRODUCT_VISION.md) and [the parallel implementation plan](IMPLEMENTATION_PLAN.md). The implementation plan records branch ownership, draft decisions, and remaining verification.
