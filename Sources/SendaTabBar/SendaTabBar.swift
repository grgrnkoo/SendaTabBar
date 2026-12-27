import SwiftUI

/// A destination. Pass localized labels for VoiceOver.
public struct SendaTabItem: Hashable, Sendable {
    public let title: String
    public let systemImage: String
    public let selectedSystemImage: String

    public init(_ title: String, systemImage: String, selectedSystemImage: String? = nil) {
        self.title = title
        self.systemImage = systemImage
        self.selectedSystemImage = selectedSystemImage ?? systemImage
    }
}

/// A circular button that performs a command without changing tabs.
public struct SendaTabAction {
    public let title: String
    public let systemImage: String
    public let perform: @MainActor () -> Void

    public init(_ title: String, systemImage: String, perform: @escaping @MainActor () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.perform = perform
    }
}

/// A floating bar for two to five destinations. The binding is a zero-based item index.
public struct SendaTabBar: View {
    @Binding private var selection: Int
    private let items: [SendaTabItem]
    private let leadingAction: SendaTabAction?
    private let trailingAction: SendaTabAction?
    private let hapticsEnabled: Bool
    private let onReselect: (Int) -> Void

    public init(
        selection: Binding<Int>,
        items: [SendaTabItem],
        leadingAction: SendaTabAction? = nil,
        trailingAction: SendaTabAction? = nil,
        hapticsEnabled: Bool = true,
        onReselect: @escaping (Int) -> Void = { _ in }
    ) {
        self._selection = selection
        self.items = items
        self.leadingAction = leadingAction
        self.trailingAction = trailingAction
        self.hapticsEnabled = hapticsEnabled
        self.onReselect = onReselect
    }

    public var body: some View {
        Bridge(bar: self)
            .id(items)
            .frame(maxWidth: .infinity)
            .frame(height: SendaTabBarView.height)
    }

    private struct Bridge: UIViewRepresentable {
        let bar: SendaTabBar

        func makeUIView(context: Context) -> SendaTabBarView {
            SendaTabBarView(items: bar.items, selectedIndex: bar.selection)
        }

        func updateUIView(_ view: SendaTabBarView, context: Context) {
            view.isEnabled = context.environment.isEnabled
            view.hapticsEnabled = bar.hapticsEnabled
            view.leadingAction = bar.leadingAction
            view.trailingAction = bar.trailingAction
            view.onSelect = { [binding = bar.$selection] index in binding.wrappedValue = index }
            view.onReselect = bar.onReselect
            view.setSelectedIndex(bar.selection, animated: !context.transaction.disablesAnimations)
        }
    }
}
