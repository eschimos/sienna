# Sienna Studio for iPhone and iPad

Swift 6 and SwiftUI, iOS 26.1 and later, no dependencies. Open `SiennaStudio.xcodeproj` and run.

Four mineral presets, each in light and dark; an inspector that copies any colour as HEX, OKLCH or CSS
variable; and an export of all tokens as CSS or SwiftUI.

The colours are not worked out in Swift. `SiennaStudio/Resources/Palettes.json` is written by the
website's own colour code, and CI fails when the two differ. After a palette change, in `app/`:

```sh
pnpm exec vitest run tests/ios-palettes.test.ts -u
```

Build and test:

```sh
xcodebuild -project SiennaStudio.xcodeproj -scheme SiennaStudio -destination 'platform=iOS Simulator,name=iPhone 17 Pro' test
xcodebuild -project SiennaStudio.xcodeproj -scheme SiennaStudio -destination 'generic/platform=iOS' build
```
