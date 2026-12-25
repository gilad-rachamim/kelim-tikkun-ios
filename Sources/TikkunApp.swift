import SwiftUI

@main
struct TikkunApp: App {
    init() {
        #if DEBUG
        if ProcessInfo.processInfo.environment["UITEST_RESET"] != nil {
            for k in ["fontSize", "mode"] { UserDefaults.standard.removeObject(forKey: k) }
        }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            MainView()
                .environment(\.layoutDirection, .rightToLeft)
                .environment(\.locale, Locale(identifier: "he_IL"))
                .preferredColorScheme(.dark)
        }
    }
}
