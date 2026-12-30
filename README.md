# Sonia

Sonia is an iPhone app that turns the paper medical history of one or more animals into a calendar, a searchable list and a chat with Claude. It is an internal app and is being built in packages. The plan is in the [architecture and spec](https://claude.ai/artifact/2Cwe23fPzDbX7TgfZ6Euv6).

Right now the app opens on sample data (a fictional dog and cat) and shows plain first versions of its screens.

## Run it

You need Xcode 27.2 or another Xcode with Swift 6.2 or later.

```sh
Scripts/generate-project.sh
open App/SoniaCalendar.xcodeproj
```

The Xcode project is generated from [App/project.yml](App/project.yml) and is not in the repository. Add the launch argument `-empty` to see the app without any animal.

## Layout

| Path | Contents | May import |
| --- | --- | --- |
| `Sources/SoniaCore` | Types, protocols, sample data. No UI, no database, no network | Nothing |
| `Sources/SoniaDesign` | Colours, type, stickers, paper, the month calendar | Core |
| `Sources/SoniaData` | SQLite stores, scan files, search index, export | Core |
| `Sources/SoniaAI` | Claude client, extraction, chat engine | Core |
| `Sources/SoniaFeatures` | The screens, one folder each | Core, Design |
| `App` | The app target, which connects the modules, and its UI tests | All |
| `Sources/SubscriptionCalendar` | The original calendar, kept until its fork is in SoniaDesign | Nothing |

[Docs/Contracts.md](Docs/Contracts.md) explains the types and protocols that the packages share.

## Tests

| What | Command | Where |
| --- | --- | --- |
| Core, Data and AI | `swift test` | Linux |
| All modules | `xcodebuild test -scheme SoniaCalendar-Package -destination 'platform=iOS Simulator,name=iPhone 18 Pro'` | Mac |
| The app | `xcodebuild test -project App/SoniaCalendar.xcodeproj -scheme SoniaCalendar -destination 'platform=iOS Simulator,name=iPhone 18 Pro'` | Mac |

GitHub Actions runs all three on every pull request and keeps the app's screenshots with the run.

## TestFlight

The TestFlight workflow builds `main` and uploads it for internal testers. [Docs/TestFlight.md](Docs/TestFlight.md) has the setup and the steps.

## Origin

The calendar comes from [subscription-calendar](https://github.com/zhast/subscription-calendar), the calendar of OpenRenewals. This project diverges from it on purpose. See the [source map](Docs/Source.md) and the [MIT license](LICENSE).
