# Contributing

For a bug report, include the device or simulator, iOS and Xcode versions, the number of tabs and side actions, and the gesture that triggered it. A short screen recording of the demo helps with timing issues. Please leave private app data out of recordings.

## Run the examples

Open `Examples/Showcase.xcodeproj` with Xcode 26 or later. Choose **Showcase** and run on an iPhone simulator. Both the SwiftUI and UIKit examples use the checkout directly. Press **⌘U** to run the interaction test.

## Run the tests

From the repository root, replace the placeholder with an available simulator UUID.

```sh
xcrun simctl list devices available
DESTINATION='platform=iOS Simulator,id=YOUR_SIMULATOR_UUID'
xcodebuild test -scheme SendaTabBar -destination "$DESTINATION"
xcodebuild test -project Examples/Showcase.xcodeproj -scheme Showcase -destination "$DESTINATION"
```

## Code map

- [SendaTabBar.swift](Sources/SendaTabBar/SendaTabBar.swift) defines the public items, actions and SwiftUI bridge.
- [SendaTabBarView.swift](Sources/SendaTabBar/SendaTabBarView.swift) handles gestures, the selection mask, springs and feedback. A display link samples the moving lens to drive stretch and settle.
- [TrayLayout.swift](Sources/SendaTabBar/TrayLayout.swift) computes hit targets and frames. Include narrow and right-to-left cases for layout changes.
- [TrayStyle.swift](Sources/SendaTabBar/TrayStyle.swift) holds the tuning values. [GlassSurface.swift](Sources/SendaTabBar/GlassSurface.swift) handles the material fallback.

For interaction changes, try a tap, a hold, a fast drag beyond both edges and a second tap before the first motion finishes. Check Reduce Motion and both appearances. Include a short before-and-after recording with visual changes when possible.
