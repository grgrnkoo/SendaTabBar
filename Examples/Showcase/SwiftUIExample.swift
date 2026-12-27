import SwiftUI
import SendaTabBar

@main
struct Showcase: App {
    var body: some Scene {
        WindowGroup { SwiftUIExample() }
    }
}

struct SwiftUIExample: View {
    @State private var selection = 0
    @State private var favorites = Set<Int>()
    @State private var settings = false
    @State private var haptics = true
    @State private var showFavorite = true
    @State private var showUIKit = false
    @State private var showLabels = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let tabs: [SendaTabItem] = [
        .init("Sunrise", systemImage: "sunrise", selectedSystemImage: "sunrise.fill"),
        .init("Day", systemImage: "sun.max", selectedSystemImage: "sun.max.fill"),
        .init("Night", systemImage: "moon.stars", selectedSystemImage: "moon.stars.fill")
    ]

    private var favorite: SendaTabAction {
        let saved = favorites.contains(selection)
        return .init(saved ? "Remove favorite" : "Favorite", systemImage: saved ? "heart.fill" : "heart") {
            if saved { favorites.remove(selection) } else { favorites.insert(selection) }
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            ZStack {
                Landscape(phase: selection)
                    .id(selection)
                    .transition(.opacity)
            }
            .ignoresSafeArea()
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.32), value: selection)

            if showLabels {
                VStack(spacing: 12) {
                    Text("LAKE SERIES   /   0\(selection + 1)")
                        .font(.caption2.monospaced().weight(.medium)).tracking(2)
                    Text(["First light", "High noon", "Blue hour"][selection])
                        .font(.system(size: 56, design: .serif).weight(.medium))
                        .tracking(-2).minimumScaleFactor(0.6).lineLimit(1)
                }
                .foregroundStyle(selection == 2 ? Color.white : Color(white: 0.12))
                .padding(.horizontal)
                .padding(.top, 38)
                .frame(maxHeight: .infinity, alignment: .top)
            }

            SendaTabBar(
                selection: $selection, items: tabs,
                leadingAction: .init("Options", systemImage: "slider.horizontal.3") { settings = true },
                trailingAction: showFavorite ? favorite : nil,
                hapticsEnabled: haptics,
                onReselect: { _ in showLabels.toggle() }
            )
            .padding(.bottom, 8)
        }
        .preferredColorScheme(selection == 2 ? .dark : .light)
        .sheet(isPresented: $settings) {
            NavigationStack {
                Form {
                    Section {
                        Toggle("Haptics", isOn: $haptics)
                        Toggle("Favorite button", isOn: $showFavorite)
                        Toggle("Captions", isOn: $showLabels)
                    } footer: {
                        Text("Drag across the icons or hold one to select it. Tap the selected tab again to toggle captions.")
                    }
                    Section {
                        Button("Open UIKit example") { showUIKit = true }
                    }
                }
                .navigationTitle("Options")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("Done") { settings = false } }
            }
            .presentationDetents([.medium, .large])
            .fullScreenCover(isPresented: $showUIKit) { UIKitDemo() }
        }
    }
}

private struct UIKitDemo: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> UIKitExample { UIKitExample() }
    func updateUIViewController(_ controller: UIKitExample, context: Context) {}
}
