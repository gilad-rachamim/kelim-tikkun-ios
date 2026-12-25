import SwiftUI

/// ספר התורה: קלף בין שני עצי חיים, ודפדוף בעמודות מימין לשמאל
struct ScrollPanel: View {
    var tokens: [Token]
    var mode: Mode
    var size: Double
    var verse: String?
    @State private var page: Int? = 0

    var body: some View {
        HStack(spacing: 0) {
            EtzChaim()
            GeometryReader { geo in
                content(geo.size)
            }
            .background(Theme.parchment)
            EtzChaim()
        }
    }

    private func content(_ s: CGSize) -> some View {
        let pad = 8.0
        let width = max(60, s.width - pad * 2 - ColumnCanvas.margin)
        let lh = ColumnCanvas.lineHeight(size)
        let foot = 52.0, counter = 20.0
        let per = Int((s.height - foot - counter - pad) / lh)
        let columns = Typeset.columns(Typeset.lines(tokens, width: width, size: size), perColumn: per)
        return VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 0) {
                    ForEach(columns.indices, id: \.self) { i in
                        VStack(spacing: 0) {
                            ColumnView(lines: columns[i], mode: mode, size: size)
                                .frame(height: lh * Double(columns[i].count))
                            Spacer(minLength: 0)
                            notes(columns[i]).frame(height: foot)
                        }
                        .padding(.horizontal, pad)
                        .padding(.top, pad)
                        .frame(width: s.width)
                        .id(i)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $page)
            Text(verbatim: "עמודה \(Engine.hebrewNumber((page ?? 0) + 1)) מתוך \(Engine.hebrewNumber(columns.count))")
                .font(.system(size: 12))
                .foregroundStyle(Theme.ink.opacity(0.75))
                .frame(height: counter)
                .accessibilityIdentifier("counter")
        }
        .onAppear {
            guard let verse else { return }
            let i = columns.firstIndex { $0.contains { $0.words.contains { $0.word.verse == verse } } }
            if let i { DispatchQueue.main.async { page = i } }
        }
    }

    @ViewBuilder private func notes(_ lines: [Line]) -> some View {
        let all = lines.flatMap { $0.notes }
        if mode == .chumash, !all.isEmpty {
            Text(verbatim: all.joined(separator: "   "))
                .font(.custom("TikkunChumash-Regular", fixedSize: 14))
                .foregroundStyle(Color(Typeset.qere))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
                .accessibilityIdentifier("qere-notes")
        } else {
            Color.clear
        }
    }
}

private struct EtzChaim: View {
    var body: some View {
        VStack(spacing: 0) {
            knob
            RoundedRectangle(cornerRadius: 5)
                .fill(LinearGradient(colors: [Theme.walnutDark, Theme.walnut, Theme.walnutDark], startPoint: .leading, endPoint: .trailing))
                .frame(width: 14)
            knob
        }
        .frame(width: 18)
        .accessibilityHidden(true)
    }
    private var knob: some View {
        Circle().fill(Theme.walnut).overlay(Circle().stroke(Theme.silver, lineWidth: 2)).frame(width: 18, height: 18)
    }
}
