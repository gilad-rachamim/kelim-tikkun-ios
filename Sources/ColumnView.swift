import SwiftUI

/// ציור עמודה אחת. ב-UIKit כדי לשלוט במקום המדויק של כל מילה
final class ColumnCanvas: UIView {
    var lines: [Line] = []
    var mode: Mode = .tikkun
    var size = 23.0
    static let margin = 30.0
    static func lineHeight(_ size: Double) -> Double { ceil(size * 1.85) }

    override func draw(_ rect: CGRect) {
        let lh = Self.lineHeight(size)
        let right = bounds.width - Self.margin
        let base = Double(Typeset.font(.chumash, size).ascender)
        let numberAttrs: [NSAttributedString.Key: Any] = [
            .font: Typeset.font(.chumash, size * 0.42), .foregroundColor: Typeset.ink.withAlphaComponent(0.65),
        ]
        for (n, line) in lines.enumerated() {
            let baseline = Double(n) * lh + lh * 0.68
            for p in line.words {
                let s = Typeset.string(p.word, mode, size: size)
                let natural = Double(s.size().width)
                // במצב הצר מבין השניים המילה נמתחת מעט, כדי לשמור על שוליים ישרים
                let squeeze = natural > 0 ? min(1.25, p.width / natural) : 1
                let ascent = s.length > 0 ? maxAscender(s) : base
                guard let g = UIGraphicsGetCurrentContext() else { continue }
                g.saveGState()
                g.translateBy(x: right - p.x - natural * squeeze, y: baseline - ascent)
                g.scaleBy(x: squeeze, y: 1)
                s.draw(at: .zero)
                g.restoreGState()
            }
            if mode == .chumash, !line.verses.isEmpty {
                let t = NSAttributedString(string: line.verses.joined(separator: " "), attributes: numberAttrs)
                t.draw(at: CGPoint(x: bounds.width - t.size().width, y: baseline - t.size().height * 0.75))
            }
        }
    }

    private func maxAscender(_ s: NSAttributedString) -> Double {
        var a = 0.0
        s.enumerateAttribute(.font, in: NSRange(location: 0, length: s.length)) { f, _, _ in
            a = max(a, Double((f as? UIFont)?.ascender ?? 0))
        }
        return a
    }
}

struct ColumnView: UIViewRepresentable {
    var lines: [Line]
    var mode: Mode
    var size: Double

    func makeUIView(context: Context) -> ColumnCanvas {
        let v = ColumnCanvas()
        v.isOpaque = false
        v.backgroundColor = .clear
        v.contentMode = .redraw
        v.isAccessibilityElement = true
        v.accessibilityIdentifier = "column"
        v.accessibilityTraits = .staticText
        return v
    }

    func updateUIView(_ v: ColumnCanvas, context: Context) {
        v.lines = lines
        v.mode = mode
        v.size = size
        v.accessibilityLabel = lines.map { $0.words.map { $0.word.text(mode) }.joined(separator: " ") }.joined(separator: " ")
        v.accessibilityValue = mode.rawValue
        v.setNeedsDisplay()
    }
}
