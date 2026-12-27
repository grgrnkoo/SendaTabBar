# SendaTabBar

A floating tab bar for SwiftUI and UIKit. Tap a tab, press and hold, or drag the selection across the icons. The glass lens stretches with your gesture, then settles into a translucent pill.

<p align="center">
  <img src="Docs/interaction.gif" width="540" alt="The selection moves from sunrise to daylight and slides into night. The heart button marks a favorite without switching tabs.">
</p>

**iOS 17+** · **Xcode 26+** · **Swift Package Manager** · **MIT** · No dependencies

- Use two to five SF Symbol tabs with optional buttons on either side.
- Give each tab a selected symbol. A moving mask reveals it as the lens passes over the icon.
- Pick up a spring animation mid-flight. Haptics follow the landing.
- Get Liquid Glass on iOS 26 and later, with a material blur on earlier versions.
- Supports VoiceOver labels, right-to-left layouts, Reduce Motion and Increase Contrast.

## Try it

Clone the repo and open [Showcase.xcodeproj](Examples/Showcase.xcodeproj) in Xcode. Choose the **Showcase** scheme and run on an iPhone simulator. The project uses the local package.

```sh
git clone https://github.com/grgrnkoo/SendaTabBar.git
open SendaTabBar/Examples/Showcase.xcodeproj
```

Slide between sunrise, noon and night. Tap the active tab to hide the caption, or the heart to save the current scene. Open the sliders button to try the UIKit example, disable haptics or remove the trailing button.

## Install

In Xcode, choose **File → Add Package Dependencies**, paste the repository URL below, and add the **SendaTabBar** product to your app target.

```text
https://github.com/grgrnkoo/SendaTabBar.git
```

For a Swift package, add the dependency to your manifest and the product to your target.

```swift
// Package dependencies
.package(url: "https://github.com/grgrnkoo/SendaTabBar.git", from: "0.1.0")

// Target dependencies
.product(name: "SendaTabBar", package: "SendaTabBar")
```

## SwiftUI

Your view owns the selected index and the content. This example uses a bottom safe area inset to keep the last row reachable.

```swift
import SwiftUI
import SendaTabBar

struct LibraryView: View {
    @State private var selection = 0
    @State private var adding = false

    private let tabs: [SendaTabItem] = [
        .init("Library", systemImage: "books.vertical", selectedSystemImage: "books.vertical.fill"),
        .init("Saved", systemImage: "bookmark", selectedSystemImage: "bookmark.fill"),
        .init("Profile", systemImage: "person", selectedSystemImage: "person.fill")
    ]

    var body: some View {
        NavigationStack {
            List(1...40, id: \.self) { row in
                Text("\(tabs[selection].title) · \(row)")
            }
            .navigationTitle(tabs[selection].title)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                SendaTabBar(
                    selection: $selection,
                    items: tabs,
                    trailingAction: .init("Add", systemImage: "plus") { adding = true }
                )
                .padding(.bottom, 8)
            }
            .sheet(isPresented: $adding) { Text("New item") }
        }
    }
}
```

For an edge-to-edge background, place the bar in a bottom overlay as in the [SwiftUI example](Examples/Showcase/SwiftUIExample.swift). If you already use a `TabView`, give its pages matching integer tags and hide the system bar with `.toolbar(.hidden, for: .tabBar)` on each page.

## UIKit

Add a `SendaTabBarView` to your controller. It supplies its own height. Pin its sides to the safe area and leave the full available width for layout.

```swift
import UIKit
import SendaTabBar

final class LibraryController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        let bar = SendaTabBarView(items: [
            .init("Library", systemImage: "books.vertical"),
            .init("Saved", systemImage: "bookmark")
        ])
        bar.onSelect = { [weak self, weak bar] index in
            self?.title = bar?.items[index].title
        }
        bar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(bar)
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            bar.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            bar.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -8)
        ])
        title = bar.items[bar.selectedIndex].title
    }
}
```

Use `bar.setSelectedIndex(1, animated: true)` when your controller changes pages. Programmatic changes leave callbacks silent. See the [UIKit example](Examples/Showcase/UIKitExample.swift) for a complete controller with a Next button.

## Behavior

| Option | What it does |
| --- | --- |
| `selection` / `selectedIndex` | Zero-based item index. Keep it in range when changing the SwiftUI items array. |
| `selectedSystemImage` | Uses the original symbol with a heavier weight when omitted. |
| `leadingAction` / `trailingAction` | Either, both or neither. Each button runs a closure and leaves the selected index alone. |
| `onReselect` | Receives the active index on a repeat tap. Useful for scrolling to the top. |
| `hapticsEnabled` | Defaults to `true`. Try it on a physical device. |
| `.disabled(true)` / `isEnabled = false` | Disables the tabs and side buttons together. |

Pass localized titles for accessibility. The icons mirror their positions in right-to-left layouts while the logical indices stay the same. The control is 60 points tall. Give it at least 320 points of width for five tabs and two side actions to retain 44-point targets.

## Contributing

Bug reports and small pull requests are welcome. [Contributing](CONTRIBUTING.md) covers local tests and where to tune the motion.

Released under the [MIT License](LICENSE).

## Where it came from

I built this tab bar for [Senda](https://apps.apple.com/app/id6773571740), my step tracker for iPhone. As the project evolved, I ended up taking the tab bar in a different direction. I still love how this version feels, so I’m open-sourcing it in case it finds a home in your app.
