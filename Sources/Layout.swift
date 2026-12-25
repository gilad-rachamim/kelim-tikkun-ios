import UIKit

/// מילה או רווח פרשה בתוך שורה. x נמדד מהקצה הימני
struct Placed {
    var word: Word
    var x: Double
    var width: Double
}

struct Line {
    var words: [Placed] = []
    var verses: [String] {
        words.filter { $0.word.startsVerse }.map { w in
            let p = w.word.verse.split(separator: ":").compactMap { Int($0) }
            return p[1] == 1 ? "\(Engine.hebrewNumber(p[0])):א" : Engine.hebrewNumber(p[1])
        }
    }
    var notes: [String] { words.flatMap { $0.word.notes } }
}

enum Typeset {
    static let ink = UIColor(red: 0x1E / 255, green: 0x18 / 255, blue: 0x12 / 255, alpha: 1)
    static let qere = UIColor(red: 0x8A / 255, green: 0x1F / 255, blue: 0x2D / 255, alpha: 1)

    static func font(_ mode: Mode, _ size: Double) -> UIFont {
        UIFont(name: mode == .tikkun ? "TikkunScroll-Medium" : "TikkunChumash-Regular", size: size)
            ?? .systemFont(ofSize: size)
    }

    static func string(_ word: Word, _ mode: Mode, size: Double) -> NSAttributedString {
        let para = NSMutableParagraphStyle()
        para.baseWritingDirection = .rightToLeft
        let out = NSMutableAttributedString()
        for r in word.runs(mode) {
            out.append(NSAttributedString(string: r.text, attributes: [
                .font: font(mode, size * r.scale),
                .foregroundColor: r.qere ? qere : ink,
                .paragraphStyle: para,
            ]))
        }
        return out
    }

    /// הרוחב הגדול מבין שני המצבים, כדי שהשורות יהיו זהות בתיקון ובחומש
    static func width(_ word: Word, size: Double) -> Double {
        ceil(max(string(word, .tikkun, size: size).size().width, string(word, .chumash, size: size).size().width))
    }

    static func lines(_ tokens: [Token], width: Double, size: Double) -> [Line] {
        let space = size * 0.28
        var lines: [Line] = []
        var row: [(Word, Double, Double)] = []   // מילה, רוחב, רווח לפניה
        var used = 0.0, gap = 0.0

        func close(justify: Bool) {
            guard !row.isEmpty else { return }
            var extra = 0.0
            if justify, row.count > 1 {
                extra = max(0, (width - used) / Double(row.count - 1))
            }
            var x = 0.0
            var line = Line()
            for (i, item) in row.enumerated() {
                x += item.2 + (i > 0 ? extra : 0)
                line.words.append(Placed(word: item.0, x: x, width: item.1))
                x += item.1
            }
            lines.append(line)
            row = []
            used = 0
        }

        for t in tokens {
            switch t {
            case .word(let w):
                let ww = min(Self.width(w, size: size), width)
                var before = row.isEmpty ? gap : max(space, gap)
                if !row.isEmpty, used + before + ww > width {
                    close(justify: true)
                    before = 0
                }
                row.append((w, ww, min(before, width - ww)))
                used += row.last!.2 + ww
                gap = 0
            case .setuma: gap = size * 3
            case .song: gap = size * 1.6
            case .petucha:
                close(justify: false)
                lines.append(Line())
                gap = 0
            }
        }
        close(justify: false)
        while lines.last?.words.isEmpty == true { lines.removeLast() }
        return lines
    }

    static func columns(_ lines: [Line], perColumn: Int) -> [[Line]] {
        var out: [[Line]] = []
        var page: [Line] = []
        for l in lines {
            if page.isEmpty, l.words.isEmpty { continue }
            page.append(l)
            if page.count == max(1, perColumn) { out.append(page); page = [] }
        }
        if !page.isEmpty { out.append(page) }
        return out
    }
}
