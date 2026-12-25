import XCTest
@testable import Tikkun

final class TikkunTests: XCTestCase {
    private let lib = Library.shared

    func testStoreRequirements() {
        let info = Bundle.main.infoDictionary ?? [:]
        XCTAssertFalse((info["CFBundleDisplayName"] as? String ?? "").isEmpty)
        XCTAssertEqual((info["UISupportedInterfaceOrientations"] as? [String])?.count, 4)
        XCTAssertNotNil(info["NSMicrophoneUsageDescription"])
        XCTAssertNotNil(UIFont(name: "TikkunScroll-Medium", size: 20))
        XCTAssertNotNil(UIFont(name: "TikkunChumash-Regular", size: 20))
    }

    private func words(_ book: Int, _ c: Int, _ v: Int) -> [Word] {
        lib.tokens([Span(book: book, c1: c, v1: v, c2: c, v2: v)]).compactMap { if case .word(let w) = $0 { return w }; return nil }
    }

    private func text(_ w: [Word], _ mode: Mode) -> String { w.map { $0.text(mode) }.joined(separator: " ") }

    func testBereshit() {
        let w = words(0, 1, 1)
        XCTAssertEqual(text(w, .tikkun), "בראשית ברא אלהים את השמים ואת הארץ")
        XCTAssertNotEqual(text(w, .chumash), text(w, .tikkun))
        XCTAssertEqual(Engine.bare(text(w, .chumash)), text(w, .tikkun))
        XCTAssertEqual(w.first?.tikkun.first?.scale, 1.5, "בית רבתי")
    }

    func testLargeLettersShema() {
        let large = words(4, 6, 4).flatMap(\.tikkun).filter { $0.scale > 1 }.map(\.text)
        XCTAssertEqual(large, ["ע", "ד"])
    }

    func testKetivQere() {
        for (book, c, v, ketiv, qere) in [(0, 8, 17, "הוצא", "היצא"), (4, 33, 2, "אשדת", "אש דת")] {
            let w = words(book, c, v)
            XCTAssertTrue(text(w, .tikkun).contains(ketiv), text(w, .tikkun))
            XCTAssertTrue(Engine.bare(text(w, .chumash)).contains(qere))
            XCTAssertFalse(Engine.bare(text(w, .chumash)).contains(ketiv))
            XCTAssertTrue(w.flatMap(\.chumash).contains { $0.qere })
            XCTAssertTrue(w.flatMap(\.notes).contains { $0.contains(ketiv) })
        }
    }

    func testEveryReadingBuildsBareText() {
        for p in lib.parashot {
            for i in 0..<8 {
                let spans = lib.spans(p, i, week: nil)
                if spans.isEmpty { XCTAssertEqual(p.id, "vzot-haberachah"); continue }
                let tokens = lib.tokens(spans)
                XCTAssertFalse(tokens.isEmpty, p.id)
                for case .word(let w) in tokens {
                    let bad = w.text(.tikkun).unicodeScalars.filter {
                        !(0x05D0...0x05EA).contains($0.value) && ![0x20, 0x05C4, 0x05C6].contains($0.value)
                    }
                    if !bad.isEmpty { XCTFail("\(p.id) \(w.verse) \(bad.map { String($0.value, radix: 16) })"); return }
                }
            }
        }
    }

    func testWeeks() {
        XCTAssertEqual(lib.upcoming(from: "2026-12-25")?.id, "vayechi")
        let w = lib.next("mishpatim", from: "2026-02-01")
        XCTAssertEqual(w?.why, "שבת שקלים")
        XCTAssertEqual(lib.spans(lib.parasha("mishpatim")!, 7, week: w), [Span(book: 1, c1: 30, v1: 11, c2: 30, v2: 16)])
        XCTAssertTrue(lib.weeks.allSatisfy { lib.parasha($0.id) != nil })
        XCTAssertEqual(Dates.hebrew("2026-12-26"), "ט״ז בטבת תשפ״ז")
    }

    func testLayoutSameInBothModes() {
        let tokens = lib.tokens(lib.spans(lib.parasha("bereshit")!, 0, week: nil))
        let lines = Typeset.lines(tokens, width: 280, size: 23)
        XCTAssertGreaterThan(lines.count, 10)
        for line in lines {
            for p in line.words {
                XCTAssertGreaterThanOrEqual(p.x, -0.5)
                XCTAssertLessThanOrEqual(p.x + p.width, 281)
            }
        }
        let count = tokens.filter { if case .word = $0 { return true }; return false }.count
        XCTAssertEqual(lines.reduce(0) { $0 + $1.words.count }, count)
    }
}
