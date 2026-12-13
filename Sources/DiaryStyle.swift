import SwiftUI

enum DiaryStyle {
    static let sage = color(light: 0x455C35, dark: 0xB7D099)
    static let ink = color(light: 0x49332B, dark: 0xF8E5D3)
    static let muted = color(light: 0x796055, dark: 0xD3B3A1)
    static let cream = color(light: 0xFFF8EC, dark: 0x30251F)
    static let paper = color(light: 0xFFFCF5, dark: 0x392B24)
    static let peach = color(light: 0xFBE2D5, dark: 0x4C322A)
    static let line = color(light: 0xE4BDA7, dark: 0x825D4D)

    private static func color(light: UInt32, dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let hex = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: Double((hex >> 16) & 255) / 255,
                           green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255, alpha: 1)
        })
    }
}

struct PaperCard: ViewModifier {
    var tint = DiaryStyle.paper

    func body(content: Content) -> some View {
        content
            .background(tint, in: RoundedRectangle(cornerRadius: 14))
            .overlay {
                RoundedRectangle(cornerRadius: 14)
                    .strokeBorder(DiaryStyle.line, style: StrokeStyle(lineWidth: 1, dash: [5, 3]))
                    .allowsHitTesting(false)
            }
    }
}

struct PaintedMood: View {
    let mood: Mood
    var size: CGFloat = 32

    private var pigment: Color {
        switch mood {
        case .joyful: Color(red: 1, green: 0.79, blue: 0.43)
        case .calm: Color(red: 0.73, green: 0.82, blue: 0.54)
        case .neutral: Color(red: 0.95, green: 0.75, blue: 0.63)
        case .low: Color(red: 0.69, green: 0.80, blue: 0.89)
        case .tense: Color(red: 0.80, green: 0.72, blue: 0.88)
        }
    }

    var body: some View {
        Canvas { context, canvas in
            let scale = canvas.width / 40
            var context = context
            context.scaleBy(x: scale, y: scale)
            let pencil = Color(red: 0.35, green: 0.22, blue: 0.17)
            let stroke = StrokeStyle(lineWidth: 1.45, lineCap: .round, lineJoin: .round)
            let face = Path { path in
                path.move(to: CGPoint(x: 20, y: 4))
                path.addCurve(to: CGPoint(x: 36, y: 21), control1: CGPoint(x: 30, y: 3), control2: CGPoint(x: 35, y: 11))
                path.addQuadCurve(to: CGPoint(x: 19, y: 36), control: CGPoint(x: 36, y: 36))
                path.addQuadCurve(to: CGPoint(x: 4, y: 21), control: CGPoint(x: 4, y: 35))
                path.addQuadCurve(to: CGPoint(x: 20, y: 4), control: CGPoint(x: 3, y: 6))
                path.closeSubpath()
            }
            context.fill(face, with: .color(pigment))
            for index in 0..<9 {
                let x = Double(8 + index * 2)
                let y = Double(12 + (index * 7) % 15)
                let fleck = CGRect(x: x, y: y, width: 7, height: 0.8)
                context.fill(Path(ellipseIn: fleck), with: .color(.white.opacity(0.32)))
            }
            context.stroke(face, with: .color(pencil), style: stroke)
            for x in [10.0, 25.0] {
                context.fill(Path(ellipseIn: CGRect(x: x, y: 22, width: 5.5, height: 3.3)),
                             with: .color(Color(red: 0.90, green: 0.39, blue: 0.34).opacity(0.52)))
            }
            for x in [13.0, 25.0] {
                if mood == .calm || mood == .joyful {
                    let eye = Path { $0.move(to: CGPoint(x: x - 2, y: 19)); $0.addQuadCurve(to: CGPoint(x: x + 2, y: 19), control: CGPoint(x: x, y: 14)) }
                    context.stroke(eye, with: .color(pencil), style: stroke)
                } else {
                    context.fill(Path(ellipseIn: CGRect(x: x - 1, y: 17, width: 2.6, height: 3.2)), with: .color(pencil))
                }
            }
            let mouth = Path { path in
                path.move(to: CGPoint(x: 16, y: 25))
                switch mood {
                case .joyful, .calm:
                    path.addQuadCurve(to: CGPoint(x: 24, y: 25), control: CGPoint(x: 20, y: mood == .joyful ? 32 : 29))
                case .neutral:
                    path.addLine(to: CGPoint(x: 24, y: 25))
                case .low:
                    path.addQuadCurve(to: CGPoint(x: 24, y: 25), control: CGPoint(x: 20, y: 20))
                case .tense:
                    path.addLines([CGPoint(x: 18, y: 23), CGPoint(x: 21, y: 26), CGPoint(x: 24, y: 24)])
                }
            }
            context.stroke(mouth, with: .color(pencil), style: stroke)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct SproutMark: View {
    var body: some View {
        Canvas { context, _ in
            var stem = Path()
            stem.move(to: CGPoint(x: 14, y: 24))
            stem.addQuadCurve(to: CGPoint(x: 14, y: 12), control: CGPoint(x: 15, y: 19))
            context.stroke(stem, with: .color(DiaryStyle.sage), style: StrokeStyle(lineWidth: 1.7, lineCap: .round))
            let leaves = Path { path in
                path.move(to: CGPoint(x: 14, y: 14))
                path.addQuadCurve(to: CGPoint(x: 3, y: 5), control: CGPoint(x: 2, y: 16))
                path.addQuadCurve(to: CGPoint(x: 14, y: 14), control: CGPoint(x: 12, y: 3))
                path.addQuadCurve(to: CGPoint(x: 25, y: 3), control: CGPoint(x: 14, y: 3))
                path.addQuadCurve(to: CGPoint(x: 14, y: 14), control: CGPoint(x: 27, y: 12))
            }
            context.fill(leaves, with: .color(DiaryStyle.sage.opacity(0.75)))
            context.stroke(leaves, with: .color(DiaryStyle.sage), lineWidth: 0.8)
        }
        .frame(width: 28, height: 25)
        .accessibilityHidden(true)
    }
}
