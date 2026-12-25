import SwiftUI

struct CreditsView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("נוסח התורה") {
                    Text("\"מקרא על פי המסורה\" מוויקיטקסט, דרך Sefaria. רישיון CC BY-SA. טעם עליון לעשרת הדברות: ויקיטקסט.")
                    Text("בטקסט שלנו 304,801 אותיות, לפי המסורה שלו. ההפרש מהמספר המקובל, 304,805, לא נבדק.")
                }
                Section("לוח הקריאה") {
                    Text("פרשות, עליות ומפטירים: Hebcal (רישיון CC BY 4.0) ו-Sefaria. לפי מנהג ארץ ישראל.")
                }
                Section("גופנים") {
                    Text("גופני התיקון והחומש ברישיון SIL Open Font License.")
                }
                Section("רישיון הנתונים") {
                    Text("קובצי הנתונים של האפליקציה זמינים ברישיון CC BY-SA.")
                    Link("קוד וקבצים ב-GitHub", destination: URL(string: "https://github.com/gilad-rachamim/kelim-tikkun-ios")!)
                }
                Section {
                    Text("מיזם הכלים של גילעד רחמים. בחינם, בלי הרשמה ובלי פרסומות.")
                }
            }
            .navigationTitle("קרדיטים ומקורות")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("סגור") { dismiss() } } }
        }
    }
}
