# tarataram implementation plan

The first release follows the family cooking loop in [PRODUCT_VISION.md](PRODUCT_VISION.md). It uses one Flutter codebase for iOS 17+ and Android API 26+. The web target provides a local preview and a way to exercise shared UI and domain logic during development.

## Parallel work

| Branch | Owns | Acceptance |
| --- | --- | --- |
| `codex/foundation` | Flutter runners, shared models and store, localization, design tokens, seed data | A new vault opens with four recipes, survives restart, and enforces child mode at its write boundary. |
| `codex/cookbook` | Cookbook, filters, recipe detail and editor, voice memories | Find recipes in both languages, scale ingredients, edit recipes, and attach or play a voice memory. |
| `codex/cooking-planner` | Guided cooking, reflection, reminder extraction, pantry and planner | Complete the cook loop offline, move meals, and calculate pantry and food-group suggestions. |
| `codex/capture` | Capture UI, on-device input, editable drafts, HTTPS import | Four capture modes open an editor. Partial imports stay editable and private destinations are blocked. |
| `codex/family-sharing` | Family controls, snapshots and conflicts, file handoff, PDF, app integration | Set the active cook, export and reimport recipes, and generate a printable Telugu and English PDF. |

Foundation establishes the shared interfaces before feature branches diverge. Give each feature its own worktree and directory. Feature branches own their tests and changes within those directories. Keep package and runner changes coordinated centrally. Run checks on an integration branch before advancing local `main`. Integrate with named merge commits so that each feature remains reviewable. Leave optional improvements on a branch based on the integrated result.

## Decisions for the draft

- Seed cooked rice, tomato rice, upma, and perugannam. Use the vision’s Telugu spellings pending household review.
- Default snapshot exports to recipes without family names, voice files, or cooking and edit history. Let the sender opt into memories, names, and cook history before export.
- “Talk to me later” closes the reflection. Completing a cook can still be visible in activity history.
- Child mode allows temporary cooking controls and reading or playing memories. Persistent edits, reflections, planning, and import are disabled until an adult returns the app to edit mode.
- Keep nutrition estimates local and use explicit unknown values. Keep optional account and USDA integrations out of the release scope.

## Verification

Run formatting, analysis, domain and widget tests, and the integrated signature scenario. Verify recipe deduplication, child-mode writes, acknowledgments, whistle and timer controls, meal movement, snapshot conflicts, and Telugu PDF output. Exercise the app at phone width, including keyboard dismissal and larger text. Build and launch on an iOS simulator and run Android checks where the toolchain is available. Record which OS-level steps, especially microphone, camera, file handoff, and cross-device sharing, were verified on a device.

## Integration review

The local `codex/integration` branch carries the feature merge commits and integrated checks. `main` is at the product-vision commit pending remaining mobile verification. The weekly shopping-list prototype lives on `codex/improvement-shopping-list` for separate review.

### Flutter and web

- Static analysis and formatting passed. All 33 unit and widget tests passed.
- The release web build passed. The two cross-feature tests exercised capture through save, and the cook-to-reflection-to-reminder flow.
- A four-page A4 PDF containing the seed recipes was rendered and visually checked after fixing mixed-script fonts.

### Android emulator

- Built a debug APK and launched it on a Pixel 7 emulator running Android 16 (API 36).
- Three on-device checks passed covering the Telugu cookbook and cook-mode wake lock, local Latin-script OCR, and WAV playback.
- An Android `file://` intent and a `content://` intent with read permission both opened the snapshot import confirmation. The test suite exercised Keep, Replace, and Duplicate using the same import store methods.

### iPhone Simulator and remaining device checks

- Built and launched the app on an iPhone 18 Pro simulator with iOS 27.2. The initial cookbook and four recipes rendered successfully. Broader iOS device-flow verification remains open.
- Physical microphone and camera permissions, installed speech-language models, and cross-phone AirDrop or WhatsApp handoff remain to be exercised. Photo OCR uses the bundled Latin-script recognizer.
- Rex ran the environment setup, builds, and verification. Codex worked in separate worktrees. Claude Code is installed through its npm launcher and needs sign-in for a review pass.

- Android scroll-boundary behavior was checked across Cookbook, Planner, and More. The emulator recorded, saved, and played a WAV memory in a device test. Physical microphone sound quality still needs checking.
