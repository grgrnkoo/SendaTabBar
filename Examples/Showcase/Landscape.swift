import SwiftUI

/// Vector scenery for the demo. Each scene uses the same shoreline and a different palette.
struct Landscape: View {
    let phase: Int

    private let palettes: [[UInt32]] = [
        [0xFFAC8B, 0xFFEAC3, 0xFFE7AB, 0xE78D71, 0xA25458, 0x562F46, 0x291F33],
        [0x68B9D2, 0xE1F8EF, 0xFFFBCF, 0x64AFAE, 0x347C85, 0x19485A, 0x082A37],
        [0x101937, 0x9567A4, 0xFFEBC3, 0x60568C, 0x353F71, 0x1C284E, 0x0A1126]
    ]

    var body: some View {
        let colors = palettes[phase].map { rgb in
            Color(red: Double(rgb >> 16) / 255, green: Double(rgb >> 8 & 255) / 255, blue: Double(rgb & 255) / 255)
        }
        Canvas { context, size in
            let w = size.width, h = size.height
            let horizon = h * 0.62
            func noise(_ i: Int) -> CGFloat {
                let n = sin(CGFloat(i) * 12.9898) * 43758.5453
                return n - floor(n)
            }
            func gradient(_ rect: CGRect, _ stops: [Color]) {
                context.fill(Path(rect), with: .linearGradient(Gradient(colors: stops),
                    startPoint: CGPoint(x: 0, y: rect.minY), endPoint: CGPoint(x: 0, y: rect.maxY)))
            }
            gradient(CGRect(origin: .zero, size: size), [colors[0], colors[1], colors[2]])
            let x = w * [0.68, 0.35, 0.62][phase]
            let y = h * [0.435, 0.335, 0.375][phase]
            let radius = min(w, h) * (phase == 2 ? 0.076 : 0.145)
            if phase == 2 {
                for i in 1...140 {
                    let dot = 0.5 + noise(i) * 1.5
                    let rect = CGRect(x: w * noise(i + 201), y: h * noise(i + 401) * 0.5, width: dot, height: dot)
                    context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(0.65)))
                }
            }
            let sun = CGRect(x: x - radius, y: y - radius, width: 2 * radius, height: 2 * radius)
            context.fill(Path(ellipseIn: sun), with: .color(Color(white: 1).opacity(0.9)))
            for layer in 0...3 {
                let n = CGFloat(layer)
                var ridge = Path()
                ridge.move(to: CGPoint(x: 0, y: horizon))
                for i in 0...440 {
                    let t = CGFloat(i) / 440
                    let slope = (layer.isMultiple(of: 2) ? t : 1 - t)
                    let rough = sin(41*t + n) * 0.005 + sin(126*t) * 0.002 + noise(i) * 0.003
                    let base = 0.401 + n * 0.052 + slope * 0.095 + sin(8*t + n * 2) * 0.034
                    let level = min(horizon, (base + rough) * h)
                    ridge.addLine(to: CGPoint(x: w * t, y: level))
                }
                ridge.addLine(to: CGPoint(x: w, y: horizon))
                ridge.closeSubpath()
                context.fill(ridge, with: .color(colors[3 + layer]))
            }
            gradient(CGRect(x: 0, y: horizon, width: w, height: h - horizon), [colors[1], colors[3], colors[5]])
            for i in 1...450 {
                let depth = noise(i)
                let span = w * (0.01 + noise(i + 510) * 0.055) * (depth + 0.25)
                let center = w * noise(i + 1000)
                let rect = CGRect(x: center - span / 2, y: horizon + depth * (h - horizon),
                                  width: span, height: 0.5 + depth * 1.2)
                let glow = abs(center - x) < (0.4 + depth) * radius * noise(i + 809)
                context.fill(Path(rect), with: .color(glow ? colors[2].opacity(0.8) : colors[5].opacity(0.14)))
            }
            for side in 0...1 {
                var forest = Path()
                let edge = side == 0 ? 0.0 : w
                forest.move(to: CGPoint(x: edge, y: h))
                for i in 0...75 {
                    let t = CGFloat(i) / 75
                    let px = edge + (side == 0 ? 1 : -1) * t * w * 0.54
                    let py = h * (0.77 + 0.25 * t + sin(9 * t + CGFloat(side)) * 0.03)
                    let tree = h * (1 - t) * (0.055 + noise(i + side * 78) * 0.14)
                    forest.addLine(to: CGPoint(x: px, y: py))
                    for direction in [-1.0, 1.0] as [CGFloat] {
                        var pine = Path()
                        pine.move(to: CGPoint(x: px, y: py - tree))
                        for k in 1...12 {
                            let fraction = CGFloat(k) / 12
                            let dx = tree * direction * fraction * 0.16
                            let dy = py - tree * (1 - fraction)
                            pine.addLine(to: CGPoint(x: px + dx, y: dy))
                            pine.addLine(to: CGPoint(x: px + dx * 0.36, y: dy - tree * 0.034))
                        }
                        pine.addLine(to: CGPoint(x: px, y: py + 2))
                        context.fill(pine, with: .color(colors[6]))
                    }
                }
                forest.addLine(to: CGPoint(x: edge, y: h))
                context.fill(forest, with: .color(colors[6]))
            }
        }
        .accessibilityHidden(true)
    }
}
