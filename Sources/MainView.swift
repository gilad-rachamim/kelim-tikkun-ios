import SwiftUI

struct MainView: View {
    @StateObject private var recorder = Recorder()
    @AppStorage("mode") private var modeName = Mode.tikkun.rawValue
    @AppStorage("fontSize") private var fontSize = 0.0
    @AppStorage("seenGuide") private var seenGuide = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.scenePhase) private var phase
    @State private var parashaID = ""
    @State private var aliyah = 0
    @State private var peek = false
    @State private var sheet: Sheet?
    @State private var confirmDelete = false

    enum Sheet: String, Identifiable { case picker, guide, credits; var id: String { rawValue } }

    private let library = Library.shared
    private var today: String { Dates.today }
    private var parasha: Parasha { library.parasha(parashaID) ?? library.parashot[0] }
    private var week: Week? { library.next(parasha.id, from: today) }
    private var spans: [Span] { library.spans(parasha, aliyah, week: week) }
    private var size: Double { fontSize > 0 ? fontSize : (typeSize.isAccessibilitySize ? 27 : 23) }
    private var mode: Mode { Mode(rawValue: modeName) ?? .tikkun }
    private var shown: Mode { peek ? .chumash : mode }
    private var key: String { "\(parasha.id)-\(aliyah)" }

    var body: some View {
        VStack(spacing: 8) {
            header
            chips
            if spans.isEmpty {
                Text("בקריאה זו אין מפטיר").foregroundStyle(Theme.silver).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollPanel(tokens: library.tokens(spans), mode: shown, size: size, verse: startVerse)
                    .id("\(key)-\(size)")
            }
            controls
        }
        .padding(.horizontal, 6)
        .background(Theme.velvet.ignoresSafeArea())
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .onAppear(perform: start)
        .onChange(of: phase) { _, p in if p != .active { recorder.stop(); peek = false } }
        .sheet(item: $sheet) { s in
            Group {
                switch s {
                case .picker: ParashaPicker(current: parasha.id) { select($0) }
                case .guide: GuideView { seenGuide = true; sheet = nil }
                case .credits: CreditsView()
                }
            }
            .environment(\.layoutDirection, .rightToLeft)
        }
        .alert("אין הרשאה למיקרופון", isPresented: $recorder.denied) {
            Button("להגדרות") { if let u = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(u) } }
            Button("ביטול", role: .cancel) {}
        } message: { Text("כדי להקליט תרגול, אשרו את המיקרופון בהגדרות.") }
        .confirmationDialog("למחוק את ההקלטה?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("כן, למחוק", role: .destructive) { recorder.delete(key) }
        }
    }

    private var startVerse: String? {
        #if DEBUG
        return ProcessInfo.processInfo.environment["UITEST_VERSE"]
        #else
        return nil
        #endif
    }

    private func start() {
        UIApplication.shared.isIdleTimerDisabled = true
        guard parashaID.isEmpty else { return }
        parashaID = library.upcoming(from: today)?.id ?? library.parashot[0].id
        #if DEBUG
        let env = ProcessInfo.processInfo.environment
        if let p = env["UITEST_PARASHA"] { parashaID = p }
        if let a = env["UITEST_ALIYAH"].flatMap({ Int($0) }) { aliyah = a }
        #endif
        if !seenGuide { sheet = .guide }
    }

    private func select(_ id: String) {
        recorder.stop()
        parashaID = id
        aliyah = 0
        sheet = nil
    }

    private var header: some View {
        HStack(spacing: 4) {
            Button { sheet = .picker } label: {
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 4) {
                        Text(verbatim: "פרשת \(parasha.name)").font(.title3.bold()).lineLimit(1).minimumScaleFactor(0.6)
                        Image(systemName: "chevron.down").font(.caption)
                    }
                    Text(verbatim: subtitle).font(.caption).lineLimit(1).minimumScaleFactor(0.7)
                }
            }
            .accessibilityIdentifier("parasha")
            Spacer(minLength: 0)
            Menu {
                Button("אותיות גדולות יותר", systemImage: "plus.magnifyingglass") { fontSize = min(34, size + 2) }
                Button("אותיות קטנות יותר", systemImage: "minus.magnifyingglass") { fontSize = max(17, size - 2) }
                Button("קרדיטים ומקורות", systemImage: "info.circle") { sheet = .credits }
            } label: { icon("textformat.size") }
            .accessibilityLabel("גודל אותיות ומקורות")
            Button { sheet = .guide } label: { icon("questionmark.circle") }
                .accessibilityLabel("מדריך")
        }
        .foregroundStyle(Theme.parchment)
    }

    private var subtitle: String {
        guard let w = week else { return library.title(spans) }
        return [w.why, Dates.hebrew(w.date)].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private func icon(_ name: String) -> some View {
        Image(systemName: name).font(.title3).frame(width: 44, height: 44)
    }

    private var chips: some View {
        VStack(spacing: 3) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 4), spacing: 4) {
                ForEach(0..<8, id: \.self) { i in
                    Button { recorder.stop(); aliyah = i } label: {
                        HStack(spacing: 3) {
                            Text(verbatim: aliyahNames[i]).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.6)
                            if recorder.saved.contains("\(parasha.id)-\(i)") {
                                Circle().fill(Theme.record).frame(width: 7, height: 7)
                            }
                        }
                        .frame(maxWidth: .infinity, minHeight: 34)
                        .foregroundStyle(i == aliyah ? Theme.ink : Theme.parchment)
                        .background(RoundedRectangle(cornerRadius: 8).fill(i == aliyah ? Theme.parchment : Color.white.opacity(0.1)))
                    }
                    .accessibilityIdentifier("aliyah-\(i)")
                    .accessibilityValue(recorder.saved.contains("\(parasha.id)-\(i)") ? "מוקלט" : "")
                }
            }
            Text(verbatim: library.title(spans)).font(.caption2).foregroundStyle(Theme.silver)
                .lineLimit(1).minimumScaleFactor(0.6).accessibilityIdentifier("range")
        }
    }

    private var controls: some View {
        VStack(spacing: 6) {
            Picker("מצב תצוגה", selection: $modeName) {
                Text("תיקון").tag(Mode.tikkun.rawValue)
                Text("חומש").tag(Mode.chumash.rawValue)
            }
            .pickerStyle(.segmented)
            HStack(spacing: 8) {
                Button {
                    if recorder.recording { recorder.stop() } else { recorder.start(key) }
                } label: {
                    label(recorder.recording ? "stop.fill" : "mic.fill", recorder.recording ? "עצירה" : "הקלטה",
                          Theme.record)
                }
                .accessibilityIdentifier("record")
                yad
                if recorder.saved.contains(key) {
                    Button {
                        if recorder.playing { recorder.stop() } else { modeName = Mode.chumash.rawValue; recorder.play(key) }
                    } label: { label(recorder.playing ? "stop.fill" : "play.fill", recorder.playing ? "עצירה" : "השמעה", Theme.walnut) }
                        .accessibilityIdentifier("play")
                    Button { confirmDelete = true } label: {
                        Image(systemName: "trash").foregroundStyle(Theme.silver).frame(width: 36, height: 48)
                    }
                    .accessibilityLabel("מחיקת ההקלטה")
                }
            }
        }
        .padding(.bottom, 4)
    }

    private func label(_ symbol: String, _ text: String, _ color: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: symbol)
            Text(verbatim: text).lineLimit(1).minimumScaleFactor(0.6)
        }
        .font(.subheadline.bold())
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, minHeight: 48)
        .background(RoundedRectangle(cornerRadius: 12).fill(color))
    }

    /// היד: לוחצים ומחזיקים כדי להציץ בניקוד ובטעמים
    private var yad: some View {
        HStack(spacing: 4) {
            Image(systemName: "hand.point.up.left.fill")
            Text("להציץ").lineLimit(1).minimumScaleFactor(0.6)
        }
        .font(.subheadline.bold())
        .foregroundStyle(Theme.ink)
        .frame(maxWidth: .infinity, minHeight: 48)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.silver.opacity(mode == .tikkun ? (peek ? 0.7 : 1) : 0.35)))
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in if mode == .tikkun { peek = true } }
            .onEnded { _ in peek = false })
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("יד: לחצו והחזיקו להצצה בניקוד")
        .accessibilityIdentifier("yad")
        .accessibilityAddTraits(.isButton)
    }
}
