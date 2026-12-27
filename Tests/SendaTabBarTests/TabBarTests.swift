import Testing
import UIKit
@testable import SendaTabBar

struct LayoutTests {
    @Test func controlsFitWithoutOverlap() {
        for width: CGFloat in [320, 375, 402, 430, 768] {
            let bounds = CGRect(x: 0, y: 0, width: width, height: 60)
            for count in 2...5 {
                for mask in 0..<4 {
                    let leading = mask & 1 != 0
                    let trailing = mask & 2 != 0
                    let l = TrayLayout.make(in: bounds, count: count, leading: leading, trailing: trailing, rtl: false)
                    let r = TrayLayout.make(in: bounds, count: count, leading: trailing, trailing: leading, rtl: true)
                    #expect(l.capsuleFrame == r.capsuleFrame)
                    #expect(l.leadingFrame == r.trailingFrame)
                    #expect(l.trailingFrame == r.leadingFrame)
                    #expect(l.capsuleFrame.width >= CGFloat(count * 44))
                    #expect(bounds.contains(l.capsuleFrame))
                    #expect(l.leadingFrame.isEmpty == !leading)
                    #expect(l.trailingFrame.isEmpty == !trailing)
                    for frame in [l.leadingFrame, l.trailingFrame] where !frame.isEmpty {
                        #expect(frame.width >= 44)
                        #expect(bounds.contains(frame))
                        #expect(!frame.intersects(l.capsuleFrame) || frame.intersection(l.capsuleFrame).isEmpty)
                    }
                }
            }
        }
    }

    @Test func originalThreeTabSpacing() {
        let layout = TrayLayout.make(in: CGRect(x: 0, y: 0, width: 375, height: 60),
                                     count: 3, leading: true, trailing: true, rtl: false)
        #expect(layout.leadingFrame.minX == 24)
        #expect(layout.capsuleFrame.width == 187)
        #expect(layout.trailingFrame.minX - layout.capsuleFrame.maxX == 10)
    }

    @Test func indicatorStaysInsideAndFlicksClamp() {
        let size = CGSize(width: 232, height: 60)
        for index in 0..<3 {
            let frame = TrayLayout.selectionIndicatorFrame(inCapsuleOfSize: size, index: index, count: 3)
            #expect(frame.minX >= 4 && frame.maxX <= 228)
            #expect(frame.height == 52)
            #expect(TrayLayout.tabIndex(atX: frame.midX, inCapsuleOfWidth: size.width, count: 3) == index)
        }
        #expect(TrayLayout.tabIndex(atX: -400, inCapsuleOfWidth: size.width, count: 3) == 0)
        #expect(TrayLayout.tabIndex(atX: 900, inCapsuleOfWidth: size.width, count: 3) == 2)
    }
}

@MainActor
struct TabBarTests {
    let items = [SendaTabItem("Browse", systemImage: "map"), SendaTabItem("Saved", systemImage: "bookmark")]

    // SwiftPM runs without UIApplication. Invoke the registered target directly.
    private func activate(_ button: UIButton, in bar: SendaTabBarView) throws {
        let name = try #require(button.actions(forTarget: bar, forControlEvent: .touchUpInside)?.first)
        _ = bar.perform(NSSelectorFromString(name), with: button)
    }

    @Test func programmaticSelectionDoesNotEchoAndVoiceOverCanReselect() throws {
        let bar = SendaTabBarView(items: items)
        var changes: [Int] = []
        var repeats: [Int] = []
        bar.onSelect = { changes.append($0) }
        bar.onReselect = { repeats.append($0) }
        bar.setSelectedIndex(1, animated: false)
        bar.setSelectedIndex(5, animated: false)
        #expect(bar.selectedIndex == 1)
        #expect(changes.isEmpty)
        let buttons = bar.subviews.compactMap { $0 as? UIButton }
        let saved = try #require(buttons.first { $0.accessibilityLabel == "Saved" })
        #expect(saved.accessibilityTraits.contains(.selected))
        try activate(saved, in: bar)
        #expect(repeats == [1])
        try activate(buttons[0], in: bar)
        #expect(changes == [0])
        #expect(!saved.accessibilityTraits.contains(.selected))
        bar.isEnabled = false
        #expect(buttons.allSatisfy { !$0.isEnabled })
    }

    @Test func actionsUseCurrentClosureAndLeaveSelectionAlone() throws {
        var value = 0
        let bar = SendaTabBarView(items: items, selectedIndex: 1)
        bar.frame = CGRect(x: 0, y: 0, width: 375, height: 60)
        bar.layoutIfNeeded()
        let point = CGPoint(x: 70, y: 30)
        #expect(!bar.point(inside: point, with: nil))
        bar.leadingAction = SendaTabAction("Add", systemImage: "plus") { value = 1 }
        bar.layoutIfNeeded()
        let button = try #require(bar.hitTest(point, with: nil) as? UIButton)
        bar.leadingAction = SendaTabAction("Add", systemImage: "plus") { value = 2 }
        try activate(button, in: bar)
        #expect(value == 2)
        #expect(bar.selectedIndex == 1)
        bar.leadingAction = nil
        #expect(!bar.point(inside: point, with: nil))
    }

    @Test func rightToLeftKeepsLogicalIndices() {
        let bar = SendaTabBarView(items: items)
        bar.semanticContentAttribute = .forceRightToLeft
        bar.frame = CGRect(x: 0, y: 0, width: 375, height: 60)
        bar.layoutIfNeeded()
        let buttons = bar.subviews.compactMap { $0 as? UIButton }
        #expect(buttons[0].frame.midX > buttons[1].frame.midX)
    }
}
