import Foundation

/// מצב תצוגה: תיקון (כמו בספר תורה) או חומש (ניקוד וטעמים)
enum Mode: String { case tikkun, chumash }

struct Run: Equatable {
    var text: String
    var scale: Double = 1
    var qere: Bool = false
}

struct Word: Equatable {
    var tikkun: [Run]
    var chumash: [Run]
    var verse: String          // "פרק:פסוק" במספרים
    var startsVerse = false
    var notes: [String] = []   // כתיב וקרי לתחתית העמודה
    func runs(_ mode: Mode) -> [Run] { mode == .tikkun ? tikkun : chumash }
    func text(_ mode: Mode) -> String { runs(mode).map(\.text).joined() }
}

enum Token: Equatable {
    case word(Word)
    case setuma, petucha, song
}

enum Engine {
    /// מסיר ניקוד, טעמים ופסק; מקף הופך לרווח. ניקוד עליון (05C4) ונון הפוכה (05C6) נשארים
    static func bare(_ s: String) -> String {
        var out = String.UnicodeScalarView()
        for u in s.unicodeScalars {
            switch u.value {
            case 0x05BE: out.append(" ")
            case 0x0591...0x05AF, 0x05B0...0x05BD, 0x05BF...0x05C3, 0x05C7, 0x05BA, 0x034F, 0x2009: continue
            default: out.append(u)
            }
        }
        return String(out)
    }

    static func parse(_ verse: String, chapter: Int, number: Int) -> [Token] {
        var tokens: [Token] = []
        var first = true
        for part in verse.components(separatedBy: " ") where !part.isEmpty {
            switch part {
            case "§": tokens.append(.setuma)
            case "¶": tokens.append(.petucha)
            case "~": tokens.append(.song)
            default:
                var w = word(part)
                w.verse = "\(chapter):\(number)"
                w.startsVerse = first
                first = false
                tokens.append(.word(w))
            }
        }
        return tokens
    }

    private static func word(_ s: String) -> Word {
        var tikkun: [Run] = [], chumash: [Run] = [], notes: [String] = []
        var buffer = "", scale = 1.0
        func flush() {
            guard !buffer.isEmpty else { return }
            chumash.append(Run(text: buffer, scale: scale))
            let b = bare(buffer)
            if !b.isEmpty { tikkun.append(Run(text: b, scale: scale)) }
            buffer = ""
        }
        var i = s.unicodeScalars.startIndex
        let u = s.unicodeScalars
        while i < u.endIndex {
            let c = u[i]
            if c == "+" || c == "=" {
                flush()
                scale = scale == 1 ? (c == "+" ? 1.5 : 0.7) : 1
            } else if c == "[" {
                flush()
                var k = "", q = "", inQ = false
                i = u.index(after: i)
                while i < u.endIndex, u[i] != "]" {
                    if u[i] == "|" { inQ = true }
                    else {
                        let ch: Unicode.Scalar = u[i] == "_" ? " " : u[i]
                        if inQ { q.unicodeScalars.append(ch) } else { k.unicodeScalars.append(ch) }
                    }
                    i = u.index(after: i)
                }
                tikkun.append(Run(text: bare(k), scale: scale))
                chumash.append(Run(text: q, scale: scale, qere: true))
                notes.append("כתיב \(bare(k)) · קרי \(q)")
            } else {
                buffer.unicodeScalars.append(c)
            }
            if i < u.endIndex { i = u.index(after: i) }
        }
        flush()
        return Word(tikkun: tikkun, chumash: chumash, verse: "", notes: notes)
    }

    static func hebrewNumber(_ n: Int) -> String {
        let hundreds = ["", "ק", "ר", "ש"], tens = ["", "י", "כ", "ל", "מ", "נ", "ס", "ע", "פ", "צ"]
        let ones = ["", "א", "ב", "ג", "ד", "ה", "ו", "ז", "ח", "ט"]
        // מעל ת: תק, תר, תש...
        var s = String(repeating: "ת", count: n / 400) + hundreds[n % 400 / 100]
        let r = n % 100
        if r == 15 { s += "טו" } else if r == 16 { s += "טז" } else { s += tens[r / 10] + ones[r % 10] }
        return s
    }
}
