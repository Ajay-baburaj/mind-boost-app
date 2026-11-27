# MindBoost

MindBoost is an offline Flutter app for short brain games, a daily 30-minute workout, and seven daily habits. It opens directly to your dashboard. All exercises, artwork, typefaces, and saved data are local.

MindBoost is fully vibe coded.

<img src="docs/dashboard.png" alt="MindBoost home dashboard on a phone-sized screen" width="300">

## Run the app

The project targets Android and iOS. The source was developed with Flutter **3.35.7** and Dart **3.9.2**. Use the included lockfile for reproducible package versions.

1. Install Flutter and the toolchain for your target. For Android, use an Android SDK with platform 36, the Android command-line tools, and a full JDK 17. For iOS, use macOS with Xcode, an iOS simulator or provisioned device, and CocoaPods.
2. Extract the source archive and open a terminal in the directory containing `pubspec.yaml`.
3. Start an emulator or connect a device, then run the following commands.

```sh
flutter doctor
flutter pub get
flutter devices
flutter run
```

For a specific device use `flutter run -d DEVICE_ID`. The initial developer setup downloads packages, Gradle artifacts, and platform tooling. The installed mobile app runs in airplane mode.

### Android installation and builds

Install the supplied APK directly on an Android device, or use a connected device with USB debugging enabled.

```sh
adb install -r MindBoost-Android.apk
```

To build from source, run `flutter build apk --release`. Flutter writes the APK to `build/app/outputs/flutter-apk/app-release.apk`. The development release uses a local development signing key. Configure your own release signing identity before distributing store builds. Android requires the same signing identity for in-place updates.

### iOS

Run `flutter pub get` on macOS, start the simulator and use `flutter run`. For a physical device, open `ios/Runner.xcworkspace` in Xcode and choose your signing team under Runner. A simulator build can be produced with `flutter build ios --simulator`. The iOS runner targets iOS 13.0 or later.

## Training

| Category | Playable exercises |
| --- | --- |
| Mathematics | Quick math rotates addition, subtraction, multiplication and exact integer division. |
| Memory | Recall a briefly visible number sequence, or uncover matching cards. |
| Focus | Locate the one different number or symbol in a grid. |
| Logic | Complete number patterns and uniquely solvable Sudoku puzzles. Easy Sudoku uses a 4×4 grid. Medium and hard use 9×9 grids with different clue counts. |
| Reaction | Wait for a randomized cue. Early taps count as misses. Successful taps report milliseconds. |
| Writing | Trace letters with your left hand, starting at the numbered point. The game checks direction, stroke order, coverage and proximity to the guide. |

Each exercise has easy, medium and hard settings. You can change the default in Settings or choose a difficulty before starting.

**Daily workout.** Customize the three exercises and their individual durations. The routine must total 30 minutes. Continue playing rounds until each interval finishes. Only active foreground game time counts. Pausing, reading instructions, viewing results and spending time in other apps stop the timer. Changes to an already-started routine apply to future days.

**Pause and resume.** The back control during a game pauses play. Leave from the pause screen to keep your progress. Open the same game or daily workout and choose **Resume saved round**. A restored reaction trial gets a fresh cue. Finished tracing strokes are saved, and a stroke interrupted mid-gesture starts again.

**Habits.** Mark any of the seven daily goals complete or tap again to undo. The arrows let you review or edit prior days.

## How metrics are calculated

- **Daily score** sums points from completed games on the device’s local calendar date. A completed game earns 100 × accuracy × difficulty multiplier, rounded to a whole number. Easy, medium and hard use 1, 1.5 and 2. Reaction games also apply a speed multiplier derived from the fastest valid tap.
- **Accuracy** divides correct responses by attempts across completed games. A pair flip counts as one attempt, as does a submitted digit, completed stroke attempt, or answer, depending on the exercise.
- **Games played and best scores** count completed games, including games completed inside a workout. A timed workout interval can finish between answers. That time counts toward the circuit.
- **Training time** counts active seconds in both free play and workouts. The dashboard displays whole minutes. The workout view displays minutes and seconds.
- **Current streak** counts consecutive local calendar days with recorded training. Yesterday’s streak remains visible until the end of today.
- **Weekly performance** covers today and the previous six calendar days. Habit completion uses checked habits divided by 49 available check-ins over that period. An empty profile starts at zero.

## Local data and architecture

The app persists a versioned JSON profile through `SharedPreferencesAsync`. The Riverpod controller serializes mutations and publishes updated state after the write succeeds. Saved results, time, habit dates, settings, workout allocations, and unfinished games survive relaunch. Streaks and charts are derived from the dated records. During play, the app checkpoints time about every four seconds and saves after inputs and pauses. A forced termination may lose the most recent uncommitted input or seconds. Clearing application storage removes the local profile.

| Directory | Responsibility |
| --- | --- |
| `lib/domain/` | Catalog, profile, calendar helpers, puzzle generation, scoring, round rules and saveable game state |
| `lib/data/` | Local profile repository and shared preferences adapter |
| `lib/application/` | Riverpod providers and ordered profile mutations |
| `lib/games/` | Interactive boards, tracing canvas, lifecycle handling and workout clock |
| `lib/ui/` | Six screens, charts, typography, Material themes, original artwork and reusable components |
| `lib/main.dart` | App bootstrap, loading/error states and go_router navigation |
| `android/`, `ios/` | Native Flutter runners, launch icons and platform build configuration |
| `test/` | Domain, repository, widget, navigation and workout lifecycle tests |

## Verify

```sh
flutter analyze
flutter test
```

Tests cover every game at every difficulty, Sudoku solution uniqueness, trace validation, early reaction taps, timed recall, concurrent saves, storage failure handling, relaunch, workout editing, background pausing and circuit completion. DM Sans is bundled under the SIL Open Font License in `assets/fonts/OFL.txt`.
