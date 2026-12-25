import ExpenseCore
import SwiftData
import SwiftUI

/// 1.48: the quiet orange line "Steward's list changed · Update". It shows in Settings › Categories
/// (after the first time) and in the category chooser; it opens the same page. Nothing changes by itself.
struct StewardChangedLine: View {
    let steward: [String]
    var body: some View {
        NavigationLink { StewardCategoriesPage(steward: steward) } label: {
            Label("Steward’s list changed · Update", systemImage: "arrow.triangle.2.circlepath")
                .font(.footnote)
                .foregroundStyle(.orange)
        }
        .accessibilityIdentifier("steward-changed")
    }
}

/// The card in Settings › Categories the first time the folder holds Steward's list.
struct StewardCategoriesCard: View {
    let steward: [String]
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Steward’s categories", systemImage: "list.bullet.rectangle")
                .font(.headline)
                .foregroundStyle(.indigo)
            Text("Steward has its own list of \(steward.count) categories. Use it here too, so the two always match.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            NavigationLink { StewardCategoriesPage(steward: steward) } label: {
                Text("Use Steward’s categories")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Color.indigo))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("steward-use")
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .contain)
    }
}

/// The page behind both: the new list, then each of his old names that expenses still use,
/// with a menu to choose its Steward category. Cancel changes nothing; Use does it all at once.
struct StewardCategoriesPage: View {
    let steward: [String]
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var expenses: [Expense]
    @AppStorage(CategoryList.key) private var categoriesText = CategoryList.initial
    @AppStorage(CategoryList.defaultKey) private var defaultCategory = CategoryList.initialDefault
    /// Old name → chosen Steward name ("" = keep as it is). Filled once from the suggestions.
    @State private var chosen: [String: String] = [:]
    @State private var ready = false

    private var old: [StewardCategories.Old] {
        var counts: [String: Int] = [:]
        for e in expenses where !e.category.isEmpty { counts[e.category, default: 0] += 1 }
        return StewardCategories.plan(current: CategoryList.decode(categoriesText), steward: steward, inUse: counts)
    }

    var body: some View {
        List {
            Group {
            Section {
                ForEach(Array(steward.enumerated()), id: \.element) { index, name in
                    HStack(spacing: 12) {
                        CategoryIcon(name: name, size: 28)
                        Text(name)
                    }
                    .accessibilityIdentifier("steward-new-\(index)")
                }
            } header: {
                Text("The new list")
            } footer: {
                Text("Your list becomes exactly this, in this order. No expense is deleted.")
            }
            if !old.isEmpty {
                Section {
                    ForEach(Array(old.enumerated()), id: \.element.name) { index, item in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name)
                                Text("\(item.count) \(item.count == 1 ? "expense" : "expenses")")
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Menu {
                                Picker("Steward category", selection: binding(item)) {
                                    Text("Keep as it is").tag("")
                                    ForEach(steward, id: \.self) { Text($0).tag($0) }
                                }
                            } label: {
                                HStack(spacing: 4) {
                                    Text(binding(item).wrappedValue.isEmpty ? "Keep as it is" : binding(item).wrappedValue)
                                    Image(systemName: "chevron.up.chevron.down").font(.caption)
                                }
                                .foregroundStyle(binding(item).wrappedValue.isEmpty ? Color.secondary : Color.indigo)
                            }
                            .accessibilityIdentifier("steward-old-\(index)")
                        }
                    }
                } header: {
                    Text("Your old categories")
                } footer: {
                    Text("Choose where the expenses of each old name go. “Keep as it is” leaves them with their old name.")
                }
            }
            }
            .tightRows()
        }
        .tightList()
        .navigationTitle("Steward’s categories")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }.accessibilityIdentifier("steward-cancel")
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Use") { apply() }
                    .fontWeight(.semibold)
                    .accessibilityIdentifier("steward-apply")
            }
        }
        .onAppear {
            guard !ready else { return }
            ready = true
            for item in old { chosen[item.name] = item.suggested ?? "" }
        }
    }

    private func binding(_ item: StewardCategories.Old) -> Binding<String> {
        Binding(get: { chosen[item.name] ?? item.suggested ?? "" }, set: { chosen[item.name] = $0 })
    }

    private func apply() {
        // Every chosen old name renames its expenses.
        var moved: [String: String] = [:]
        for item in old {
            let target = chosen[item.name] ?? item.suggested ?? ""
            if !target.isEmpty { moved[item.name] = target }
        }
        for e in expenses {
            if let target = moved[e.category] { e.category = target }
        }
        // The default category follows its old name, else it is the first Steward category.
        let key = StewardCategories.key(defaultCategory)
        if let target = moved[defaultCategory] {
            defaultCategory = target
        } else if let same = steward.first(where: { StewardCategories.key($0) == key }) {
            defaultCategory = same
        } else {
            defaultCategory = steward.first ?? ""
        }
        categoriesText = CategoryList.encode(steward)
        UserDefaults.standard.set(CategoryList.encode(steward), forKey: StewardList.appliedKey)
        dismiss()
    }
}
