import ExpenseCore
import SwiftData
import SwiftUI

/// 1.44 (his pick): Statistics › "Not assigned". The expenses whose name is none of Martin, AMS
/// or Anna (the grey ones), grouped by the name they carry. Nothing else is touched.
/// 1.46 (his ask, 5 Dec 2026): each expense is listed under its group with its own three buttons,
/// and the question "Set … to …?" is asked inside the page, under the row, not in a pop-up
/// (on his iPhone the pop-up did not appear: tapping a name did nothing).
struct UnassignedScreen: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    /// What is waiting for a yes, shown under the row it belongs to.
    @State private var ask: Ask?

    /// Which expenses a tap is about: all grey ones, one group (its old name), or one expense.
    enum Target: Equatable {
        case all
        case group(String)
        case one(PersistentIdentifier)
    }

    struct Ask: Equatable {
        let target: Target
        let to: String
    }

    private var fixed: Set<String> { Set(Consumers.all) }
    private var grey: [Expense] { expenses.filter { !fixed.contains($0.consumer) } }
    private var groups: [(name: String, count: Int)] { WhoNames.unassigned(expenses.map(\.consumer), names: Consumers.all) }

    var body: some View {
        let all = grey
        List {
            Group {
            if groups.isEmpty {
                Text("Every expense is for Martin, AMS or Anna.").foregroundStyle(.secondary)
                    .accessibilityIdentifier("unassigned-empty")
            } else {
                Section {
                    Text("These expenses have another name and show a grey tag. Choose who they were for: all at once, one group, or one expense.")
                        .font(.footnote).foregroundStyle(.secondary)
                    chooser(title: Text("All \(all.count)"), target: .all, id: "all")
                }
                ForEach(Array(groups.enumerated()), id: \.element.name) { gi, g in
                    Section {
                        chooser(title: Text("All \(g.count) together"), target: .group(g.name), id: "\(gi)")
                        ForEach(Array(all.filter { $0.consumer == g.name }.enumerated()), id: \.element.id) { ei, e in
                            chooser(title: nil, expense: e, target: .one(e.persistentModelID), id: "e\(gi)-\(ei)")
                        }
                    } header: {
                        Text(g.name.isEmpty ? "(no name)" : g.name)
                    }
                }
            }
            }
            .tightRows()
        }
        .tightList()
        .navigationTitle("Not assigned")
        .navigationBarTitleDisplayMode(.inline)
        .animation(.default, value: ask)
    }

    /// A row: a title or an expense, the three names, and — after a tap — the question with
    /// "Set to …" and "Cancel" right below.
    @ViewBuilder
    private func chooser(title: Text?, expense: Expense? = nil, target: Target, id: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let title { title.font(.subheadline) }
            if let expense { ExpenseRow(expense: expense, showsDate: true) }
            HStack(spacing: 6) {
                ForEach(Array(Consumers.all.enumerated()), id: \.element) { index, name in
                    let look = Looks.consumer(name)
                    Button { ask = Ask(target: target, to: name) } label: {
                        Text(name).font(.subheadline.weight(.semibold)).lineLimit(1)
                            .foregroundStyle(look.text)
                            .frame(maxWidth: .infinity).padding(.vertical, 6)
                            .background(Capsule().fill(look.fill))
                            .contentShape(Capsule())
                    }
                    .buttonStyle(.borderless)
                    .accessibilityIdentifier("unassigned-\(id)-\(index)")
                }
            }
            if let ask, ask.target == target {
                VStack(alignment: .leading, spacing: 8) {
                    Text(question(ask)).font(.subheadline)
                        .accessibilityIdentifier("unassigned-question")
                    HStack(spacing: 10) {
                        Button { apply(ask) } label: {
                            Text("Set to \(ask.to)").font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity).padding(.vertical, 8)
                                .foregroundStyle(.white)
                                .background(Capsule().fill(Color.accentColor))
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.borderless)
                        .accessibilityIdentifier("unassigned-confirm")
                        Button { self.ask = nil } label: {
                            Text("Cancel").font(.subheadline)
                                .frame(maxWidth: .infinity).padding(.vertical, 8)
                                .background(Capsule().stroke(Color.secondary.opacity(0.5)))
                                .contentShape(Capsule())
                        }
                        .buttonStyle(.borderless)
                        .accessibilityIdentifier("unassigned-cancel")
                    }
                }
                .padding(.top, 4)
            }
        }
        .padding(.vertical, 2)
    }

    private func matches(_ e: Expense, _ target: Target) -> Bool {
        guard !fixed.contains(e.consumer) else { return false }
        switch target {
        case .all: return true
        case .group(let name): return e.consumer == name
        case .one(let id): return e.persistentModelID == id
        }
    }

    private func question(_ ask: Ask) -> String {
        let n = expenses.filter { matches($0, ask.target) }.count
        return "Set \(n) expense\(n == 1 ? "" : "s") to \(ask.to)? Their old name is replaced."
    }

    private func apply(_ ask: Ask) {
        for e in expenses where matches(e, ask.target) { e.consumer = ask.to }
        try? context.save()
        self.ask = nil
    }
}
