import AVFoundation

/// הקלטת תרגול לכל עלייה. נשמרת רק בטלפון, בתיקיית Documents
@MainActor
final class Recorder: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var recording = false
    @Published var playing = false
    @Published var saved: Set<String> = []
    @Published var denied = false
    private var recorder: AVAudioRecorder?
    private var player: AVAudioPlayer?
    private var key = ""

    private var folder: URL { FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0] }
    private func url(_ key: String) -> URL { folder.appendingPathComponent("\(key).m4a") }

    override init() {
        super.init()
        #if DEBUG
        if ProcessInfo.processInfo.environment["UITEST_RESET"] != nil {
            for f in (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [] {
                try? FileManager.default.removeItem(at: f)
            }
        }
        #endif
        refresh()
    }

    func refresh() {
        let files = (try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []
        saved = Set(files.filter { $0.hasSuffix(".m4a") }.map { String($0.dropLast(4)) })
    }

    private var fake: Bool {
        #if DEBUG
        return ProcessInfo.processInfo.environment["UITEST_FAKE_REC"] != nil
        #else
        return false
        #endif
    }

    func start(_ key: String) {
        stop()
        self.key = key
        if fake { recording = true; return }
        AVAudioApplication.requestRecordPermission { ok in
            Task { @MainActor in
                if ok { self.begin() } else { self.denied = true }
            }
        }
    }

    private func begin() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .allowBluetoothA2DP])
        try? session.setActive(true)
        let settings: [String: Any] = [AVFormatIDKey: kAudioFormatMPEG4AAC, AVSampleRateKey: 44100, AVNumberOfChannelsKey: 1]
        // לקובץ זמני, כדי שהקלטה קודמת לא תימחק אם ההקלטה נכשלת
        recorder = try? AVAudioRecorder(url: folder.appendingPathComponent("tmp.part"), settings: settings)
        recording = recorder?.record() ?? false
    }

    func stop() {
        if recording {
            if fake {
                FileManager.default.createFile(atPath: url(key).path, contents: Data([0]))
            } else if let r = recorder {
                r.stop()
                try? FileManager.default.removeItem(at: url(key))
                try? FileManager.default.moveItem(at: r.url, to: url(key))
            }
            recording = false
            recorder = nil
            refresh()
        }
        player?.stop()
        player = nil
        playing = false
    }

    func play(_ key: String) {
        stop()
        if fake { playing = true; return }
        try? AVAudioSession.sharedInstance().setCategory(.playback)
        try? AVAudioSession.sharedInstance().setActive(true)
        player = try? AVAudioPlayer(contentsOf: url(key))
        player?.delegate = self
        playing = player?.play() ?? false
    }

    func delete(_ key: String) {
        stop()
        try? FileManager.default.removeItem(at: url(key))
        refresh()
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        Task { @MainActor in self.playing = false }
    }
}
