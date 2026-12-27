import UIKit
import SendaTabBar

/// A standalone controller showing programmatic selection and a trailing action.
final class UIKitExample: UIViewController {
    private let bar = SendaTabBarView(items: [
        .init("Library", systemImage: "books.vertical", selectedSystemImage: "books.vertical.fill"),
        .init("Saved", systemImage: "bookmark", selectedSystemImage: "bookmark.fill"),
        .init("Profile", systemImage: "person", selectedSystemImage: "person.fill")
    ])
    private let heading = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground
        bar.onSelect = { [weak self] index in self?.show(index) }
        bar.trailingAction = .init("Close", systemImage: "xmark") { [weak self] in
            self?.dismiss(animated: true)
        }

        heading.font = .preferredFont(forTextStyle: .largeTitle)
        heading.adjustsFontForContentSizeCategory = true
        let next = UIButton(type: .system)
        next.setTitle("Next tab", for: .normal)
        next.addAction(UIAction { [weak self] _ in
            guard let self else { return }
            let index = (bar.selectedIndex + 1) % bar.items.count
            bar.setSelectedIndex(index, animated: true)
            show(index)
        }, for: .touchUpInside)

        let stack = UIStackView(arrangedSubviews: [heading, next])
        stack.axis = .vertical
        stack.spacing = 12
        for child in [stack, bar] {
            child.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(child)
        }
        let safe = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: safe.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: safe.centerYAnchor),
            bar.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
            bar.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
            bar.bottomAnchor.constraint(equalTo: safe.bottomAnchor, constant: -8)
        ])
        show(bar.selectedIndex)
    }

    private func show(_ index: Int) {
        heading.text = bar.items[index].title
    }
}
