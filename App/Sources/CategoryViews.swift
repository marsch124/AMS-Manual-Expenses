import ExpenseCore
import SwiftData
import SwiftUI

/// His categories, in his order, kept in UserDefaults one per line (1.3).
enum CategoryList {
    static let key = "categories"
    static let initial = encode(Categories.defaults)
    /// The category a new expense starts in when its description has none yet (1.4: Café).
    /// It follows a rename and is cleared when that category is deleted.
    static let defaultKey = "defaultCategory"
    static let initialDefault = Categories.initialDefault

    static func decode(_ text: String) -> [String] {
        text.split(separator: "\n").map(String.init)
    }

    static func encode(_ names: [String]) -> String {
        names.joined(separator: "\n")
    }

    /// A name worth adding: trimmed, not empty, not already there (any spelling).
    static func cleaned(_ name: String, in names: [String]) -> String? {
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty, !names.contains(where: { $0.lowercased() == n.lowercased() }) else { return nil }
        return n
    }
}

/// 1.49: choosing the line inside the category, same look as the category list.
/// 1.50 (his ask, "not polished"): the category with its icon at the top, the page titled with its name,
/// "No line" instead of "None", and each line with a small turn arrow in the category's colour.
struct LineChooser: View {
    @Binding var selection: String
    let lines: [String]
    let category: String
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Looks.iconsKey) private var iconsText = ""

    private var color: Color {
        Looks.color(CategoryLooks.look(for: category, custom: CategoryLooks.decode(iconsText)).color)
    }

    var body: some View {
        List {
            Section {
                choice("No line", value: "", id: "line-choice-none", arrow: false)
                ForEach(Array(lines.enumerated()), id: \.element) { index, name in
                    choice(name, value: name, id: "line-choice-\(index)", arrow: true)
                }
            } header: {
                HStack(spacing: 10) {
                    CategoryIcon(name: category, size: 28)
                    Text(category)
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .textCase(nil)
                        .accessibilityIdentifier("line-chooser-category")
                }
                .padding(.bottom, 4)
            } footer: {
                Text("The lines come from Steward. “Send to Steward” sends the line with the expense.")
            }
        }
        .navigationTitle("Line")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func choice(_ label: String, value: String, id: String, arrow: Bool) -> some View {
        Button {
            selection = value
            dismiss()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: arrow ? "arrow.turn.down.right" : "minus")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(arrow ? color : Color.secondary)
                    .frame(width: 28)
                    .accessibilityHidden(true)
                Text(label)
                    .foregroundStyle(value.isEmpty ? Color.secondary : Color.primary)
                Spacer()
                if selection == value {
                    Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                }
            }
        }
        .tint(.primary)
        .accessibilityIdentifier(id)
        .accessibilityAddTraits(selection == value ? .isSelected : [])
    }
}

/// Choosing an expense's category on the check sheet: tap one and it is chosen;
/// "New category…" adds one to the list and chooses it.
struct CategoryChooser: View {
    @Binding var selection: String
    @Environment(\.dismiss) private var dismiss
    @AppStorage(CategoryList.key) private var categoriesText = CategoryList.initial
    @State private var adding = false
    @State private var newName = ""
    /// 1.48: Steward's list when it differs from this one (nil = no folder, no file or the same).
    @State private var stewardChanged: [String]?
    @State private var stewardInUse = false

    private var names: [String] { CategoryList.decode(categoriesText) }

    var body: some View {
        List {
            if let stewardChanged {
                Section { StewardChangedLine(steward: stewardChanged) }
            }
            Section {
                choice("None", value: "", id: "category-choice-none")
                ForEach(Array(names.enumerated()), id: \.element) { index, name in
                    choice(name, value: name, id: "category-choice-\(index)", icon: true)
                }
            }
            Section {
                Button("New category…") {
                    newName = ""
                    adding = true
                }
                .accessibilityIdentifier("category-new")
            } footer: {
                if stewardInUse {
                    Text("Not in Steward yet — it will ask you when the cash page is read.")
                        .accessibilityIdentifier("category-new-note")
                }
            }
        }
        .navigationTitle("Category")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { refreshSteward() }
        .onChange(of: categoriesText) { _, _ in refreshSteward() }
        .alert("New category", isPresented: $adding) {
            TextField("Name", text: $newName)
                .accessibilityIdentifier("category-new-name")
            Button("Cancel", role: .cancel) {}
                .accessibilityIdentifier("category-new-cancel")
            Button("Add") {
                if let name = CategoryList.cleaned(newName, in: names) {
                    categoriesText = CategoryList.encode(names + [name])
                    selection = name
                    dismiss()
                } else if let existing = names.first(where: { $0.lowercased() == newName.trimmingCharacters(in: .whitespaces).lowercased() }) {
                    selection = existing
                    dismiss()
                }
            }
            .accessibilityIdentifier("category-new-add")
        }
    }

    private func refreshSteward() {
        let list = StewardList.read()
        stewardChanged = list.flatMap { StewardCategories.differs(current: names, steward: $0) ? $0 : nil }
        // His list is Steward's list (taken over here) while the file holds it, so a new name is his own.
        stewardInUse = list != nil && UserDefaults.standard.string(forKey: StewardList.appliedKey) != nil
    }

    private func choice(_ label: String, value: String, id: String, icon: Bool = false) -> some View {
        Button {
            selection = value
            dismiss()
        } label: {
            HStack(spacing: 12) {
                if icon { CategoryIcon(name: value, size: 28) }
                Text(label)
                Spacer()
                if selection == value {
                    Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                }
            }
        }
        .tint(.primary)
        .accessibilityIdentifier(id)
        .accessibilityAddTraits(selection == value ? .isSelected : [])
    }
}

/// The category whose icon is being picked, as a sheet item (1.9).
private struct Picking: Identifiable {
    let id: String
}

/// Settings › Categories: add (at the bottom), rename (tap; every expense follows), delete
/// (swipe; its expenses keep no category, after asking when some use it), reorder (Edit).
struct CategoriesScreen: View {
    @Environment(\.modelContext) private var context
    @AppStorage(CategoryList.key) private var categoriesText = CategoryList.initial
    @AppStorage(CategoryList.defaultKey) private var defaultCategory = CategoryList.initialDefault
    @Query private var expenses: [Expense]
    @State private var renaming: String?
    @State private var adding = false
    @State private var editedName = ""
    @State private var deleting: String?
    @AppStorage(Looks.iconsKey) private var iconsText = ""
    /// 1.9: the category whose icon is being picked.
    @State private var picking: String?
    /// 1.48: Steward's list when it differs from this one (nil = no folder, no file or the same).
    @State private var stewardChanged: [String]?
    /// 1.50: the lines of each category in Steward's file, shown under its name.
    @State private var stewardLines: [String: [String]] = [:]
    /// 1.50: Steward's file is there but holds no lines (an older Steward): a note says so.
    @State private var stewardWithoutLines = false

    private var names: [String] { CategoryList.decode(categoriesText) }
    private var stewardApplied: Bool { UserDefaults.standard.string(forKey: StewardList.appliedKey) != nil }

    var body: some View {
        List {
            if let list = stewardChanged {
                Section {
                    if stewardApplied { StewardChangedLine(steward: list) } else { StewardCategoriesCard(steward: list) }
                }
            }
            // 1.50: Steward's file is there but has no lines: say so, instead of showing nothing.
            if stewardWithoutLines {
                Section {
                    Text("Steward’s file has no lines yet, so no line can be picked under a category. Steward writes its lines from version 0.51 on.")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                        .accessibilityIdentifier("categories-no-lines")
                }
            }
            Section {
                ForEach(Array(names.enumerated()), id: \.element) { index, name in
                    HStack(spacing: 12) {
                        // 1.9: the icon is its own button (tap = pick another); the rest of the row renames.
                        Button { picking = name } label: { CategoryIcon(name: name, size: 34) }
                            .buttonStyle(.borderless)
                            .accessibilityLabel("Icon for \(name)")
                            .accessibilityValue(CategoryLooks.look(for: name, custom: CategoryLooks.decode(iconsText)).symbol)
                            .accessibilityIdentifier("categories-icon-\(index)")
                        Button {
                            editedName = name
                            renaming = name
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(name)
                                        if name == defaultCategory {
                                            Text("default")
                                                .font(.footnote)
                                                .foregroundStyle(.secondary)
                                                .accessibilityIdentifier("categories-default")
                                        }
                                    }
                                    // 1.50: Steward's lines of this category, under its name.
                                    let lines = StewardCategories.lines(of: name, in: stewardLines)
                                    if !lines.isEmpty {
                                        Text(lines.joined(separator: " · "))
                                            .font(.footnote)
                                            .foregroundStyle(.secondary)
                                            .multilineTextAlignment(.leading)
                                    }
                                }
                                Spacer()
                                Text("\(used(name))")
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .tint(.primary)
                        .buttonStyle(.borderless)
                        .accessibilityIdentifier("categories-row-\(index)")
                    }
                }
                .onDelete { offsets in
                    guard let index = offsets.first else { return }
                    let name = names[index]
                    if used(name) > 0 { deleting = name } else { remove(name) }
                }
                .onMove { from, to in
                    var list = names
                    list.move(fromOffsets: from, toOffset: to)
                    categoriesText = CategoryList.encode(list)
                }
            } footer: {
                Text("The number is how many expenses have the category. Tap the icon to choose another one; tap the name to rename it. A new expense starts in the default one, unless its description had another category before.")
            }
            Section {
                Button("Add category") {
                    editedName = ""
                    adding = true
                }
                .accessibilityIdentifier("categories-add")
            }
        }
        .navigationTitle("Categories")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { refreshSteward() }
        .onChange(of: categoriesText) { _, _ in refreshSteward() }
        .sheet(item: Binding(get: { picking.map(Picking.init) }, set: { picking = $0?.id })) { p in
            CategoryIconPicker(category: p.id)
        }
        .toolbar {
            EditButton().accessibilityIdentifier("categories-edit")
        }
        .alert("Rename category", isPresented: Binding(get: { renaming != nil }, set: { if !$0 { renaming = nil } })) {
            TextField("Name", text: $editedName)
                .accessibilityIdentifier("categories-rename-name")
            Button("Cancel", role: .cancel) { renaming = nil }
            Button("Save") {
                if let old = renaming { rename(old, to: editedName) }
                renaming = nil
            }
            .accessibilityIdentifier("categories-rename-save")
        } message: {
            Text("Every expense in this category moves with it.")
        }
        .alert("New category", isPresented: $adding) {
            TextField("Name", text: $editedName)
                .accessibilityIdentifier("categories-new-name")
            Button("Cancel", role: .cancel) {}
            Button("Add") {
                if let name = CategoryList.cleaned(editedName, in: names) {
                    categoriesText = CategoryList.encode(names + [name])
                }
            }
            .accessibilityIdentifier("categories-new-add")
        }
        .confirmationDialog("Delete this category?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible) {
            Button("Delete category", role: .destructive) {
                if let name = deleting { remove(name) }
                deleting = nil
            }
            .accessibilityIdentifier("categories-delete-confirm")
            Button("Keep it", role: .cancel) { deleting = nil }
        } message: {
            Text("\(used(deleting ?? "")) expenses will have no category. The expenses themselves stay.")
        }
    }

    private func refreshSteward() {
        let list = StewardList.read()
        stewardChanged = list.flatMap { StewardCategories.differs(current: names, steward: $0) ? $0 : nil }
        stewardLines = StewardList.readLines()
        stewardWithoutLines = list != nil && stewardLines.isEmpty
    }

    private func used(_ name: String) -> Int {
        expenses.filter { $0.category == name }.count
    }

    private func rename(_ old: String, to new: String) {
        let name = new.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, name != old else { return }
        if name.lowercased() != old.lowercased(), names.contains(where: { $0.lowercased() == name.lowercased() }) {
            // Renaming onto another category joins the two: its expenses move there.
            let target = names.first { $0.lowercased() == name.lowercased() }!
            for e in expenses where e.category == old { e.category = target }
            if defaultCategory == old { defaultCategory = target }
            iconsText = CategoryLooks.removed(iconsText, old)
            categoriesText = CategoryList.encode(names.filter { $0 != old })
            return
        }
        // 1.9: the icon moves with the name.
        let look = CategoryLooks.look(for: old, custom: CategoryLooks.decode(iconsText))
        iconsText = CategoryLooks.renamed(iconsText, from: old, to: name, keeping: look)
        for e in expenses where e.category == old { e.category = name }
        if defaultCategory == old { defaultCategory = name }
        categoriesText = CategoryList.encode(names.map { $0 == old ? name : $0 })
    }

    private func remove(_ name: String) {
        for e in expenses where e.category == name { e.category = "" }
        if defaultCategory == name { defaultCategory = "" }
        iconsText = CategoryLooks.removed(iconsText, name)
        categoriesText = CategoryList.encode(names.filter { $0 != name })
    }
}

/// Who an expense was for (1.6): the three names of the owner's list or Others, each in its colour.
/// 1.31 (his ask): four buttons on one line of the check sheet instead of a label that opened
/// a list. One tap chooses; the chosen one is full colour, the others a light tint of theirs.
/// Equal widths, so the four always fit on one line (a long name shrinks a little first).
struct ConsumerButtons: View {
    @Binding var selection: String

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Array(Consumers.all.enumerated()), id: \.element) { index, name in
                let chosen = selection == name
                let look = Looks.consumer(name)
                Button {
                    withAnimation(.easeOut(duration: 0.15)) { selection = name }
                } label: {
                    Text(name)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .foregroundStyle(chosen ? look.text : Looks.consumerInk(name))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(chosen ? look.fill : look.fill.opacity(0.15)))
                        .contentShape(Capsule())
                }
                // Each button takes its own tap (a plain row would pass every tap to all four).
                .buttonStyle(.plain)
                .accessibilityValue(chosen ? "Chosen" : "")
                .accessibilityIdentifier("consumer-choice-\(index)")
            }
        }
        .padding(.vertical, 2)
    }
}

/// 1.36 (his ask): how it was paid — two buttons on one line, one tap chooses. Cash is brown,
/// Card indigo (colours no other part of the check sheet uses).
struct PaymentButtons: View {
    @Binding var selection: String
    /// 1.36: small, beside the place on one line (his ask), instead of the whole width.
    var compact = false

    private static func colour(_ p: Payment) -> Color { p == .cash ? .brown : .indigo }

    var body: some View {
        HStack(spacing: 6) {
            ForEach(Payment.allCases, id: \.self) { p in
                let chosen = Payment(stored: selection) == p
                let colour = Self.colour(p)
                Button {
                    withAnimation(.easeOut(duration: 0.15)) { selection = p.rawValue }
                } label: {
                    Text(p.rawValue)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(chosen ? Color.white : colour)
                        .frame(maxWidth: compact ? nil : .infinity)
                        .padding(.horizontal, compact ? 12 : 0)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(chosen ? colour : colour.opacity(0.15)))
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityValue(chosen ? "Chosen" : "")
                .accessibilityIdentifier("payment-choice-\(p.rawValue.lowercased())")
            }
        }
        .padding(.vertical, 2)
        .fixedSize(horizontal: compact, vertical: false)
    }
}

/// Choosing the place visited (1.7): a line to type a new place, None, the places near this
/// expense's GPS fix (nearest first), then every other place used before (latest first).
/// No pop-up for the new name: a typing line at the top, which the UI tests can reach.
struct PlaceChooser: View {
    @Binding var selection: String
    let fix: Fix?
    let visits: [Visit]
    @Environment(\.dismiss) private var dismiss
    @State private var newName = ""
    /// 1.15 (his ask): the search at the top of the page.
    @State private var search = ""
    /// 1.16 (his pick): all places in one list, nearest first; remembered.
    @AppStorage("placesNearestFirst") private var nearestFirst = false
    /// 1.35: each place's small photo, by its key.
    @Query private var placePhotos: [PlacePhoto]

    private var lists: (near: [String], other: [String]) {
        var c = Places.choices(at: fix, history: visits)
        // A place typed on this sheet but not saved yet is still offered.
        if !selection.isEmpty, !(c.near + c.other).contains(where: { $0.lowercased() == selection.lowercased() }) {
            c.other.insert(selection, at: 0)
        }
        return c
    }

    /// 1.15 (his ask): how far away each place is, from this expense's GPS fix.
    private var distances: [String: Double] { Places.distances(at: fix, history: visits) }

    private var trimmed: String { newName.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        let all = lists
        let c = (near: Places.matching(all.near, search: search), other: Places.matching(all.other, search: search))
        let far = distances
        let sorted = nearestFirst && fix != nil
        let spots = Places.spots(history: visits)
        let onMap = (c.near + c.other).compactMap { n in spots[n.lowercased()].map { (name: n, spot: $0) } }
        List {
            Section {
                HStack {
                    TextField("New place", text: $newName)
                        .submitLabel(.done)
                        .onSubmit { add(c) }
                        .accessibilityIdentifier("place-new-name")
                    Button("Add") { add(c) }
                        .buttonStyle(.borderless)
                        .disabled(trimmed.isEmpty)
                        .accessibilityIdentifier("place-new-add")
                }
                choice("None", value: "", id: "place-choice-none")
            } footer: {
                if fix == nil {
                    Text("No GPS position for this expense, so no places nearby.")
                }
            }
            if sorted {
                let byDistance = Places.byDistance(c.near + c.other, distances: far)
                if !byDistance.isEmpty {
                    Section("By distance") {
                        ForEach(Array(byDistance.enumerated()), id: \.element) { index, name in
                            choice(name, value: name, id: "place-choice-\(index)", metres: far[name.lowercased()])
                        }
                    }
                }
            }
            if !sorted, !c.near.isEmpty {
                Section("Nearby") {
                    ForEach(Array(c.near.enumerated()), id: \.element) { index, name in
                        choice(name, value: name, id: "place-choice-\(index)", metres: far[name.lowercased()])
                    }
                }
            }
            if !sorted, !c.other.isEmpty {
                Section(c.near.isEmpty ? "Places" : "Other places") {
                    ForEach(Array(c.other.enumerated()), id: \.element) { index, name in
                        choice(name, value: name, id: "place-choice-\(c.near.count + index)", metres: far[name.lowercased()])
                    }
                }
            }
            // 1.17 (his pick): a small map of the places still in the list, at the bottom
            // so the list stays where it was on the half-height sheet.
            if fix != nil || !onMap.isEmpty {
                Section {
                    PlacesMap(fix: fix, places: onMap, selection: selection) { name in
                        selection = name
                        dismiss()
                    }
                    .id(onMap.map(\.name).joined(separator: "|"))   // re-fits when the search changes
                    .listRowInsets(EdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4))
                    .accessibilityIdentifier("place-map")
                }
            }
            if !search.isEmpty, c.near.isEmpty, c.other.isEmpty {
                Text("No place matches “\(search)”.").foregroundStyle(.secondary)
                    .accessibilityIdentifier("place-search-empty")
            }
        }
        .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search places")
        .toolbar {
            if fix != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(nearestFirst ? "Usual order" : "Nearest first") { nearestFirst.toggle() }
                        .accessibilityIdentifier("place-sort")
                }
            }
        }
        .navigationTitle("Place")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// A name already used (any spelling) is chosen, not added twice.
    private func add(_ c: (near: [String], other: [String])) {
        guard !trimmed.isEmpty else { return }
        selection = (c.near + c.other).first { $0.lowercased() == trimmed.lowercased() } ?? trimmed
        dismiss()
    }

    private func choice(_ label: String, value: String, id: String, metres: Double? = nil) -> some View {
        Button {
            selection = value
            dismiss()
        } label: {
            HStack {
                if !value.isEmpty, let thumb = placePhotos.first(where: { $0.key == PlacePhoto.key(value) })?.thumb {
                    PlaceThumb(data: thumb)
                        .accessibilityIdentifier("place-thumb-\(id.replacingOccurrences(of: "place-choice-", with: ""))")
                }
                Text(label)
                Spacer()
                if let metres {
                    Text(Places.distanceText(metres))
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("place-distance-\(id.replacingOccurrences(of: "place-choice-", with: ""))")
                }
                if selection == value {
                    Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                }
            }
        }
        .tint(.primary)
        .accessibilityIdentifier(id)
        .accessibilityAddTraits(selection == value ? .isSelected : [])
    }
}

/// Settings › Places (1.7): every place used, A to Z, with how many expenses have it.
/// Tap = rename on its own screen (every expense follows; onto another place's name joins
/// the two); swipe = delete after asking (its expenses keep no place, the expenses stay).
/// There is no Add here: a place exists as long as an expense has it ("New place").
struct PlacesScreen: View {
    @EnvironmentObject private var rates: ExchangeRates
    @Query private var expenses: [Expense]
    @Query private var placePhotos: [PlacePhoto]
    @Environment(\.modelContext) private var context
    @State private var deleting: String?

    /// One name per place, any spelling: the spelling of its latest expense.
    private var names: [String] {
        let c = Places.choices(at: nil, history: expenses.map(\.visit))
        return (c.near + c.other).sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }

    private func with(_ name: String) -> [Expense] {
        expenses.filter { $0.visitedPlace.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() == name.lowercased() }
    }

    var body: some View {
        List {
            Section {
                if names.isEmpty {
                    Text("No places yet. Type one under “New place” on the check sheet.")
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("places-empty")
                }
                ForEach(Array(names.enumerated()), id: \.element) { index, name in
                    NavigationLink {
                        PlaceRenameScreen(old: name, photo: photo(of: name)?.photo, thumb: photo(of: name)?.thumb) {
                            save(name, as: $0, photo: $1, thumb: $2)
                        }
                    } label: {
                        HStack {
                            PlaceThumb(data: photo(of: name)?.thumb, size: 24)
                            Text(name)
                            Spacer()
                            // 1.19 (his pick): the place's total in kronor, then how many.
                            Text(Money.kronor(Statistics.total(with(name).map(\.spend), rates: rates.table, calendar: .current).kronor)
                                 + " · \(with(name).count)")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                                .accessibilityIdentifier("places-total-\(index)")
                        }
                    }
                    .accessibilityIdentifier("places-row-\(index)")
                }
                .onDelete { offsets in
                    guard let index = offsets.first else { return }
                    deleting = names[index]
                }
            } footer: {
                Text("The number is how many expenses have the place. Tap a place to rename it or give it a photo. Swipe to the left to delete it.")
            }
        }
        .navigationTitle("Places")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Delete this place?", isPresented: Binding(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                            titleVisibility: .visible) {
            Button("Delete place", role: .destructive) {
                if let name = deleting {
                    for e in with(name) { e.visitedPlace = "" }
                    if let p = photo(of: name) { context.delete(p) }   // 1.35: its photo goes too
                }
                deleting = nil
            }
            .accessibilityIdentifier("places-delete-confirm")
            Button("Keep it", role: .cancel) { deleting = nil }
        } message: {
            Text("\(with(deleting ?? "").count) expenses will have no place. The expenses themselves stay.")
        }
    }

    private func photo(of name: String) -> PlacePhoto? {
        placePhotos.first { $0.key == PlacePhoto.key(name) }
    }

    /// 1.35: the place page's Save — the name (renaming moves the photo along) and the photo.
    private func save(_ old: String, as new: String, photo: Data?, thumb: Data?) {
        let name = new.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        // Renaming onto another place's name joins the two, in that place's spelling.
        let target = name == old ? old : (names.first { $0 != old && $0.lowercased() == name.lowercased() } ?? name)
        if target != old { for e in with(old) { e.visitedPlace = target } }
        let oldPhoto = self.photo(of: old)
        let targetPhoto = self.photo(of: target)
        if let oldPhoto, oldPhoto !== targetPhoto { context.delete(oldPhoto) }
        if let photo {
            if let targetPhoto {
                targetPhoto.photo = photo
                targetPhoto.thumb = thumb
            } else {
                context.insert(PlacePhoto(key: PlacePhoto.key(target), photo: photo, thumb: thumb))
            }
        } else if let targetPhoto, PlacePhoto.key(target) == PlacePhoto.key(old) {
            context.delete(targetPhoto)   // removed on the page
        }
    }
}

/// One place (Settings › Places): its name and, since 1.35 (his ask), its photo.
/// Cancel leaves both as they were; Save keeps them.
struct PlaceRenameScreen: View {
    let old: String
    let onSave: (String, Data?, Data?) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var photo: Data?
    @State private var thumb: Data?

    init(old: String, photo: Data?, thumb: Data?, onSave: @escaping (String, Data?, Data?) -> Void) {
        self.old = old
        self.onSave = onSave
        _photo = State(initialValue: photo)
        _thumb = State(initialValue: thumb)
    }

    var body: some View {
        Form {
            Section {
                TextField("Name", text: $name)
                    .accessibilityIdentifier("places-rename-name")
            } footer: {
                Text("Every expense at this place moves with it.")
            }
            PhotoSection(photo: $photo, thumb: $thumb, id: "place-photo")
            Section {
            } footer: {
                Text("The photo shows small beside the place’s name when you choose a place.")
            }
        }
        .navigationTitle("Place")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        .onAppear { if name.isEmpty { name = old } }
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
                    .accessibilityIdentifier("places-rename-cancel")
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") {
                    onSave(name, photo, thumb)
                    dismiss()
                }
                .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityIdentifier("places-rename-save")
            }
        }
    }
}
