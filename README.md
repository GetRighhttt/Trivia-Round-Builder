# Trivia Round Builder

![Trivia Round Builder comic artwork](Screenshots/AppStore/Artwork/2026-12-14/Comic/trivia-header-3840x1646.png)

Got time for a quick quiz? Tap **Quick Play** for 10 questions across mixed topics, or choose **Build a round** to pick your topic, difficulty, format, and length.

Trivia Round Builder is a SwiftUI game for iPhone and iPad. It started as a cartoon trivia game I built in 2022 as one of my first iOS projects. The current app pulls live questions from Open Trivia DB.

## Screenshots

### iPhone

<img src="Screenshots/comic/iPhone/01-home.png" alt="Trivia home screen with Quick Play, Pass & Play, and Build a round" width="210"> <img src="Screenshots/comic/iPhone/02-answer.png" alt="Answer feedback during a Pass & Play round" width="210"> <img src="Screenshots/comic/iPhone/03-scorecard.png" alt="Pass & Play scorecard" width="210">

### iPad

<img src="Screenshots/comic/iPad/01-home.png" alt="Trivia home screen on iPad" width="310"> <img src="Screenshots/comic/iPad/02-answer.png" alt="Answer feedback on iPad" width="310">

## Play a round

- **Quick Play** uses medium difficulty and can include multiple choice and true-or-false questions. The Help menu includes an optional offline practice question.
- **Pass & Play** lets two people take turns on one phone, with a handoff screen between questions.
- **Build a round** lets you search topics, choose a difficulty and format, and enter 1 to 50 questions. Use the 5, 10, or 20 presets for a quick setup. The builder keeps your selections as you move between screens.
- Each question accepts one answer. The game shows and announces the correct choice, then waits for you to tap **Next question**.
- On the scorecard, tap **Play again** to request the same settings or **Edit round** to change them. If a replay fails, **Back to results** returns to your scorecard.
- A streak badge appears after three or five correct answers in a row. Pass & Play counts streaks separately for each player.
- On the solo scorecard, tap **Retry missed questions** to practice just the questions you missed. Practice works offline and keeps the original score and history.

## Run the app

1. Open `Trivia.xcodeproj` in Xcode.
2. Choose the `Trivia` scheme and an iPhone or iPad simulator.
3. Run the app. The app target uses Xcode’s recommended iOS deployment target (`RECOMMENDED_IPHONEOS_DEPLOYMENT_TARGET`), which can vary with the installed Xcode version. Choose a simulator supported by that target. An internet connection is required to load categories and questions.

For a physical device, select your signing team in the app target's Signing & Capabilities settings. No API key or third-party packages are needed.

## Project layout

- `Trivia/Models`: decoded questions, answer choices, categories, and game settings.
- `Trivia/Services`: the Open Trivia DB request, response checks, and request errors.
- `Trivia/TriviaManager.swift`: loading, answer selection, scoring, and question progress. Changes to game state run on the main actor.
- `Trivia/CategoryStore.swift`: category loading and retry state for the setup screen.
- `Trivia/Views`: home, the round builder, practice, gameplay, and results.
- `Trivia/Components`: answer buttons, primary button labels, and the progress bar.
- `Trivia/Text+TriviaStyle.swift`: shared text styles.
- `Tests/TriviaCoreTests`: game state and network response tests.

The Xcode project compiles the app directly. `Package.swift` makes the models, service, and game state available to tests on macOS without an iOS simulator.

## How questions load

Rounds load when you start or replay. If too few questions match, **Edit round** opens the builder with your selections and suggests a change. If topics fail to load, you can retry or play with **All topics**.

Requests use Base64 encoding so punctuation and Unicode appear as plain text. Open Trivia DB limits question requests to one per IP address every five seconds. Start, Replay, and Retry share a cooldown, and the retry button shows the remaining wait. See the [API documentation](https://opentdb.com/api_config.php) for response codes and request options, and the [category endpoint](https://opentdb.com/api_category.php) for available categories.

The active round stays in memory. Recent solo round summaries and personal bests are saved on the device. Use **Share results** on either scorecard to share a score, or open the home menu to change haptic feedback.

## Check changes

Run the core tests from the repository root:

```sh
swift test
```

The tests use local responses and do not call the live API. They cover count validation, request filters, category loading and retry, both question formats, scoring, answer selection, progress, replay settings, cancellation, text decoding, HTTP failures, API rate limits, and unavailable question combinations.

Build for the iOS simulator without device signing:

```sh
xcodebuild -project Trivia.xcodeproj -scheme Trivia \
  -configuration Debug -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO build
```

For a manual check, start with Quick Play, then try counts of 1 and 50, empty text, 0, and 51 in the builder. Choose a topic and true-or-false questions, finish a round, replay, and edit the completed round's settings. Try loading with the network disconnected. Check large text sizes, a narrow screen, VoiceOver answer selection, and Reduce Motion in the optional practice round.

## Credits

Questions come from [Open Trivia DB](https://opentdb.com/) under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).

The [Cartoon Trivia README](docs/cartoon-trivia/README.md) shows the original welcome screen and explains how to run the 2022 version.

[Original game recording](https://user-images.githubusercontent.com/105057858/201753633-d30b3acb-2619-4cd9-9b70-b7c50ce67d3d.mov)
