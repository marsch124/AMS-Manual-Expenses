import ExpenseCore
import SwiftData
import SwiftUI

/// 1.44 (his pick): Statistics › "Not assigned". The expenses whose name is none of Martin, AMS
/// or Anna (the grey ones), grouped by the name they carry. One tap on a person moves a whole
/// group, or all of them, after a question. Nothing else is touched.
struct UnassignedScreen: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    /// What is waiting for a yes: the group's old name (nil = all) and the new person.
    @State private var ask: (from: String?, to: String)?

    private var groups: [(name: String, count: Int)] { WhoNames.unassigned(expenses.map(\.consumer)) }
    private var total: Int { groups.reduce(0) { $0 + $1.count } }

    var body: some View {
        List {
            if groups.isEmpty {
                Text("Every expense is for Martin, AMS or Anna.").foregroundStyle(.secondary)
                    .accessibilityIdentifier("unassigned-empty")
            } else {
                Section {
                    Text("These expenses have another name and show a grey tag. Choose who they were for.")
                        .font(.footnote).foregroundStyle(.secondary)
                    peopleRow(title: "All \(total)", from: nil, id: "all")
                }
                ForEach(Array(groups.enumerated()), id: \.element.name) { index, g in
                    Section {
                        peopleRow(title: "\(g.count) expense\(g.count == 1 ? "" : "s")", from: g.name, id: "\(index)")
                    } header: {
                        Text(g.name.isEmpty ? "(no name)" : g.name)
                    }
                }
            }
        }
        .navigationTitle("Not assigned")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog(question, isPresented: Binding(get: { ask != nil }, set: { if !$0 { ask = nil } }),
                            titleVisibility: .visible) {
            Button("Set to \(ask?.to ?? "")") { apply() }
                .accessibilityIdentifier("unassigned-confirm")
            Button("Cancel", role: .cancel) { ask = nil }
        }
    }

    private var question: String {
        guard let ask else { return "" }
        let n = ask.from.map { name in groups.first { $0.name == name }?.count ?? 0 } ?? total
        return "Set \(n) expense\(n == 1 ? "" : "s") to \(ask.to)? Their old name is replaced."
    }

    private func peopleRow(title: String, from: String?, id: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline)
            HStack(spacing: 6) {
                ForEach(Array(Consumers.all.enumerated()), id: \.element) { index, name in
                    let look = Looks.consumer(name)
                    Button { ask = (from, name) } label: {
                        Text(name).font(.subheadline.weight(.semibold)).lineLimit(1)
                            .foregroundStyle(look.text)
                            .frame(maxWidth: .infinity).padding(.vertical, 6)
                            .background(Capsule().fill(look.fill))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("unassigned-\(id)-\(index)")
                }
            }
        }
        .padding(.vertical, 2)
    }

    private func apply() {
        guard let ask else { return }
        let fixed = Set(Consumers.all)
        for e in expenses where !fixed.contains(e.consumer) && (ask.from == nil || e.consumer == ask.from) {
            e.consumer = ask.to
        }
        try? context.save()
        self.ask = nil
    }
}
