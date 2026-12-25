import SwiftUI

struct ParashaPicker: View {
    var current: String
    var select: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""

    private let library = Library.shared

    var body: some View {
        NavigationStack {
            List {
                if query.isEmpty, let w = library.upcoming(from: Dates.today), let p = library.parasha(w.id) {
                    Section("השבת הקרובה") { row(p) }
                }
                ForEach(0..<5, id: \.self) { book in
                    let list = library.parashot.filter { $0.book == book && (query.isEmpty || $0.name.contains(query)) }
                    if !list.isEmpty {
                        Section(bookNames[book]) { ForEach(list) { row($0) } }
                    }
                }
            }
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "חיפוש פרשה")
            .navigationTitle("בחירת פרשה")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("סגור") { dismiss() } } }
        }
    }

    private func row(_ p: Parasha) -> some View {
        Button { select(p.id) } label: {
            HStack {
                Text(verbatim: p.name).foregroundStyle(.white)
                Spacer()
                if p.id == current { Image(systemName: "checkmark") }
            }
        }
    }
}
