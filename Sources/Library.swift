import Foundation

struct Span: Equatable {
    var book, c1, v1, c2, v2: Int
}

struct Parasha: Identifiable, Equatable {
    var id: String
    var name: String
    var book: Int
    var aliyot: [[Int]]
    var maftir: [[Int]]
}

struct Week: Equatable {
    var date: String
    var id: String
    var why: String
    var over: [Int: [[Int]]]
}

let aliyahNames = ["ראשון", "שני", "שלישי", "רביעי", "חמישי", "שישי", "שביעי", "מפטיר"]
let bookNames = ["בראשית", "שמות", "ויקרא", "במדבר", "דברים"]

final class Library {
    static let shared = Library()
    let torah: [[[String]]]
    let parashot: [Parasha]
    let weeks: [Week]

    private struct RawParasha: Decodable {
        var id, name: String
        var book: Int
        var aliyot, maftir: [[Int]]
    }
    private struct Extra: Decodable {
        var why: String
        var over: [String: [[Int]]]
    }

    init(bundle: Bundle = .main) {
        func data(_ name: String, _ ext: String) -> Data {
            guard let url = bundle.url(forResource: name, withExtension: ext), let d = try? Data(contentsOf: url)
            else { fatalError("missing \(name).\(ext)") }
            return d
        }
        let decoder = JSONDecoder()
        torah = try! decoder.decode([[[String]]].self, from: data("torah", "json"))
        parashot = try! decoder.decode([RawParasha].self, from: data("parashot", "json"))
            .map { Parasha(id: $0.id, name: $0.name, book: $0.book, aliyot: $0.aliyot, maftir: $0.maftir) }
        weeks = String(decoding: data("weeks", "tsv"), as: UTF8.self).split(separator: "\n").map { line in
            let f = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            var why = "", over: [Int: [[Int]]] = [:]
            if f.count > 2, !f[2].isEmpty, let e = try? decoder.decode(Extra.self, from: Data(f[2].utf8)) {
                why = e.why
                for (k, v) in e.over { if let i = Int(k) { over[i] = v } }
            }
            return Week(date: f[0], id: f[1], why: why, over: over)
        }
    }

    func parasha(_ id: String) -> Parasha? { parashot.first { $0.id == id } }

    /// השבת (או שמחת תורה) הקרובה מהיום
    func upcoming(from date: String) -> Week? { weeks.first { $0.date >= date } ?? weeks.last }

    /// הפעם הבאה שקוראים פרשה מסוימת
    func next(_ id: String, from date: String) -> Week? { weeks.first { $0.date >= date && $0.id == id } }

    func spans(_ p: Parasha, _ aliyah: Int, week: Week?) -> [Span] {
        if let o = week?.over[aliyah] { return o.map { Span(book: $0[0], c1: $0[1], v1: $0[2], c2: $0[3], v2: $0[4]) } }
        if aliyah == 7 { return p.maftir.map { Span(book: $0[0], c1: $0[1], v1: $0[2], c2: $0[3], v2: $0[4]) } }
        let a = p.aliyot[aliyah]
        return [Span(book: p.book, c1: a[0], v1: a[1], c2: a[2], v2: a[3])]
    }

    func tokens(_ spans: [Span]) -> [Token] {
        var out: [Token] = []
        for (n, s) in spans.enumerated() {
            if n > 0, out.last != .petucha { out.append(.petucha) }
            for c in s.c1...s.c2 {
                let chapter = torah[s.book][c - 1]
                let from = c == s.c1 ? s.v1 : 1, to = c == s.c2 ? s.v2 : chapter.count
                for v in from...to { out += Engine.parse(chapter[v - 1], chapter: c, number: v) }
            }
        }
        return out
    }

    func title(_ spans: [Span]) -> String {
        spans.map { s in
            let end = s.c1 == s.c2 ? Engine.hebrewNumber(s.v2) : "\(Engine.hebrewNumber(s.c2)):\(Engine.hebrewNumber(s.v2))"
            return "\(bookNames[s.book]) \(Engine.hebrewNumber(s.c1)):\(Engine.hebrewNumber(s.v1))–\(end)"
        }.joined(separator: " · ")
    }
}

enum Dates {
    private static let iso: DateFormatter = {
        let f = DateFormatter()
        f.calendar = Calendar(identifier: .gregorian)
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static var today: String {
        #if DEBUG
        if let d = ProcessInfo.processInfo.environment["UITEST_DATE"] { return d }
        #endif
        return iso.string(from: Date())
    }

    static func hebrew(_ s: String) -> String {
        guard let d = iso.date(from: s) else { return s }
        let cal = Calendar(identifier: .hebrew)
        let c = cal.dateComponents([.year, .month, .day], from: d)
        let m = DateFormatter()
        m.calendar = cal
        m.locale = Locale(identifier: "he_IL")
        m.dateFormat = "MMMM"
        var day = Engine.hebrewNumber(c.day ?? 1)
        day = day.count > 1 ? String(day.dropLast()) + "״" + String(day.last!) : day + "׳"
        var year = Engine.hebrewNumber((c.year ?? 5787) % 1000)
        year = String(year.dropLast()) + "״" + String(year.last!)
        return "\(day) ב\(m.string(from: d)) \(year)"
    }
}
