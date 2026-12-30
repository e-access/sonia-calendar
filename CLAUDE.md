# Sonia

An iPhone app (SwiftUI, iOS 18.6, Swift 6 mode). The app is called Sonia, which is not the name of an animal in it. Read `README.md` for the layout and `Docs/Contracts.md` before you use or change a shared type.

- This repository is public. Never commit a real animal's data, a real scan or a key. Tests use `SampleData`.
- On Linux, run `Scripts/install-swift-linux.py`, add `/opt/swift/usr/bin` to `PATH`, then run `swift test`. It covers Core, Data and AI. Anything with SwiftUI compiles only in CI, on the macOS runner.
- The Xcode project is generated from `App/project.yml`. Change that file, not the project.
- A new target goes in `Package.swift`. Keep modules without UI outside the `#if !os(Linux)` block, so their tests stay fast.
- Each screen has its own folder in `Sources/SoniaFeatures`.
