import SwiftUI

struct GuideView: View {
    var done: () -> Void
    @State private var step = 0

    private let steps: [(String, String, String)] = [
        ("scroll.fill", "מתרגלים כמו בספר תורה", "העמודה נראית כמו בתורה: בלי ניקוד ובלי טעמים. מדפדפים לצדדים, ובוחרים פרשה בלחיצה על שמה."),
        ("hand.point.up.left.fill", "נתקעתם? היד תעזור", "לוחצים ומחזיקים את כפתור היד, והניקוד והטעמים מופיעים. כשמרפים, הם נעלמים. אפשר גם לעבור למצב חומש."),
        ("mic.fill", "מקליטים ושומעים", "מקליטים כל עלייה בנפרד ושומעים מול החומש. ההקלטות נשמרות רק בטלפון. בלחיצה הראשונה תתבקשו לאשר מיקרופון."),
    ]

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Spacer()
                Button("דלג", action: done).foregroundStyle(Theme.silver)
            }
            ScrollView {
                VStack(spacing: 20) {
                    Image(systemName: steps[step].0).font(.system(size: 56)).foregroundStyle(Theme.silver).padding(.top, 24).accessibilityHidden(true)
                    Text(verbatim: steps[step].1).font(.title2.bold())
                    Text(verbatim: steps[step].2).font(.body)
                }
                .multilineTextAlignment(.center)
                .foregroundStyle(Theme.parchment)
                .frame(maxWidth: .infinity)
            }
            Button {
                if step < steps.count - 1 { step += 1 } else { done() }
            } label: {
                Text(step < steps.count - 1 ? "הבא" : "מתחילים")
                    .font(.headline).foregroundStyle(Theme.ink)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(RoundedRectangle(cornerRadius: 14).fill(Theme.parchment))
            }
            .accessibilityIdentifier("next")
        }
        .padding(20)
        .background(Theme.velvet.ignoresSafeArea())
    }
}
