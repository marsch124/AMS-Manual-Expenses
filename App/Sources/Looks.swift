import ExpenseCore
import SwiftUI

/// 1.9: the colours and icons — categories (his choice per category, Settings › Categories)
/// and who an expense was for (his colours, 27 Oct 2026, now by place in his list: first blue,
/// second yellow, third green, Others grey).
enum Looks {
    /// UserDefaults key of his category icon choices ("name<TAB>symbol" per line).
    static let iconsKey = "categoryIcons"

    /// 1.63: the app's main colour (microphone, Go, Saved, This week), named here so that every screen
    /// takes the same one. The colour itself is the asset "AccentColor" (day and night).
    static let main = Color("AccentColor")

    /// 1.63: the Share PDF button: the orange-brown of the PDF's band and of the app icon (#D2693A).
    static let pdf = Color(red: 0.824, green: 0.412, blue: 0.227)

    /// 1.60: the place, and the check sheet's own tint: steel blue (he does not want teal in new work).
    static let place = Color(UIColor { $0.userInterfaceStyle == .dark
        ? UIColor(red: 0.50, green: 0.68, blue: 0.92, alpha: 1) : UIColor(red: 0.20, green: 0.38, blue: 0.62, alpha: 1) })

    static func color(_ name: String) -> Color {
        switch name {
        case "brown": .brown
        case "green": .green
        case "orange": .orange
        case "blue": .blue
        case "pink": .pink
        case "indigo": .indigo
        case "red": .red
        case "purple": .purple
        case "teal": .teal
        case "cyan": .cyan
        case "yellow": .yellow
        case "mint": .mint
        default: .gray
        }
    }

    /// 1.60: a category colour for words on a light tint of itself — darker by day, the colour itself by night.
    static func ink(_ name: String) -> Color {
        let less: CGFloat
        switch name {
        case "yellow": less = 0.55
        case "mint", "cyan": less = 0.65
        case "green", "teal": less = 0.7
        case "orange": less = 0.75
        case "brown": less = 0.85
        default: return color(name)
        }
        let base = UIColor(color(name))
        return Color(UIColor { trait in
            let c = base.resolvedColor(with: trait)
            guard trait.userInterfaceStyle != .dark else { return c }
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
            c.getRed(&r, green: &g, blue: &b, alpha: &a)
            return UIColor(red: r * less, green: g * less, blue: b * less, alpha: a)
        })
    }

    /// Who it was for: the label's fill, and its text colour (dark on yellow, so it can be read).
    /// By place in the list of names; a name not in the list (and Others) is grey.
    static func consumer(_ name: String) -> (fill: Color, text: Color) {
        switch Consumers.names.firstIndex(of: name) {
        case 0: (.blue, .white)
        case 1: (.yellow, .black)
        case 2: (.green, .white)
        default: (.gray, .white)
        }
    }

    /// Who it was for, as writing on a light tint of its colour: the colour itself, but a dark
    /// yellow for the second place (yellow writing cannot be read).
    static func consumerInk(_ name: String) -> Color {
        Consumers.names.firstIndex(of: name) == 1
            ? Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(red: 0.95, green: 0.78, blue: 0.2, alpha: 1) : UIColor(red: 0.6, green: 0.45, blue: 0, alpha: 1) }) : consumer(name).fill
    }
}

/// A category's white icon in its coloured circle.
struct CategoryIcon: View {
    let name: String
    var size: CGFloat = 30
    @AppStorage(Looks.iconsKey) private var iconsText = ""

    var body: some View {
        let look = CategoryLooks.look(for: name, custom: CategoryLooks.decode(iconsText))
        Image(systemName: look.symbol)
            .font(.system(size: size * 0.48, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: size, height: size)
            .background(Circle().fill(Looks.color(look.color).gradient))
            .accessibilityHidden(true)
    }
}

/// 1.60: the icon at the left of a check sheet row — white in a full-colour circle, like the category's.
struct RowIcon: View {
    let symbol: String
    let colour: Color

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 30, height: 30)
            .background(Circle().fill(colour.gradient))
            .accessibilityHidden(true)
    }
}

/// 1.60 (his ask 1): less space above and below, in every list of the app — one rule in one place.
extension View {
    /// On everything inside a list: rows as tall as their words.
    func tightRows() -> some View {
        listRowInsets(EdgeInsets(top: 4, leading: 14, bottom: 4, trailing: 14))
    }

    /// On the list itself: low rows, parts close together, no empty strip at the top.
    func tightList() -> some View {
        environment(\.defaultMinListRowHeight, 34)
            .listSectionSpacing(8)
            .contentMargins(.top, 4, for: .scrollContent)
    }
}

/// Who it was for, as a small coloured label in the lists.
struct ConsumerTag: View {
    let name: String

    var body: some View {
        let look = Looks.consumer(name)
        Text(name)
            .font(.caption2.weight(.bold))
            .foregroundStyle(look.text)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(Capsule().fill(look.fill))
            .accessibilityLabel("for \(name)")
    }
}

/// Settings › Categories: tap a category's icon to pick another one; a tap chooses and closes.
struct CategoryIconPicker: View {
    let category: String
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Looks.iconsKey) private var iconsText = ""

    var body: some View {
        let current = CategoryLooks.look(for: category, custom: CategoryLooks.decode(iconsText))
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 64), spacing: 16)], spacing: 16) {
                    ForEach(Array(CategoryLooks.choices.enumerated()), id: \.offset) { index, look in
                        Button {
                            var custom = CategoryLooks.decode(iconsText)
                            custom = custom.filter { $0.key.lowercased() != category.lowercased() }
                            custom[category] = look.symbol
                            iconsText = CategoryLooks.encode(custom)
                            dismiss()
                        } label: {
                            Image(systemName: look.symbol)
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(.white)
                                .frame(width: 56, height: 56)
                                .background(Circle().fill(Looks.color(look.color).gradient))
                                .overlay(Circle().stroke(Color.primary, lineWidth: look == current ? 3 : 0).padding(-4))
                        }
                        .accessibilityLabel(look.symbol)
                        .accessibilityIdentifier("icon-choice-\(index)")
                    }
                }
                .padding(20)
            }
            .navigationTitle(category)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .accessibilityIdentifier("icon-cancel")
                }
            }
        }
        .presentationDetents([.medium])
    }
}

extension CategoryLooks {
    /// Renaming a category keeps its look; deleting it drops his choice (1.9).
    static func renamed(_ text: String, from old: String, to new: String, keeping look: CategoryLook) -> String {
        var custom = decode(text).filter { $0.key.lowercased() != old.lowercased() && $0.key.lowercased() != new.lowercased() }
        custom[new] = look.symbol
        return encode(custom)
    }

    static func removed(_ text: String, _ name: String) -> String {
        encode(decode(text).filter { $0.key.lowercased() != name.lowercased() })
    }
}
