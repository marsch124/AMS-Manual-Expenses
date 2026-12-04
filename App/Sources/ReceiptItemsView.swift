import ExpenseCore
import SwiftUI
import Translation

/// 1.45 (his ask): the items of the receipt on the check sheet — name, price, and under it the English
/// translation once "Translate to English" has been tapped (Apple's translation, on the iPhone itself).
struct ReceiptItemsSection: View {
    @Binding var itemsText: String
    @State private var message: String?

    private var items: [ReceiptItem] { ReceiptItems.decode(itemsText) }

    var body: some View {
        if !items.isEmpty {
            Section {
                ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(item.name).font(.subheadline)
                                .accessibilityIdentifier("entry-item-\(index)")
                            if !item.english.isEmpty, item.english.lowercased() != item.name.lowercased() {
                                Text(item.english).font(.footnote).foregroundStyle(.secondary)
                                    .accessibilityIdentifier("entry-item-english-\(index)")
                            }
                        }
                        Spacer(minLength: 8)
                        Text(item.price.formatted(.number.precision(.fractionLength(2))))
                            .font(.subheadline.monospacedDigit())
                    }
                }
                .onDelete { offsets in
                    var list = items
                    list.remove(atOffsets: offsets)
                    itemsText = ReceiptItems.encode(list)
                }
                if #available(iOS 18.0, *) {
                    TranslateButton(itemsText: $itemsText, message: $message)
                }
                if let message {
                    Text(message).font(.footnote).foregroundStyle(.secondary)
                        .accessibilityIdentifier("entry-items-message")
                }
            } header: {
                Text("Items on the receipt")
            } footer: {
                Text("Read from the photo — please check. Swipe a line to remove it.")
            }
        }
    }
}

@available(iOS 18.0, *)
private struct TranslateButton: View {
    @Binding var itemsText: String
    @Binding var message: String?
    @State private var configuration: TranslationSession.Configuration?

    var body: some View {
        Button {
            message = nil
            if configuration == nil {
                configuration = .init(source: nil, target: Locale.Language(identifier: "en"))
            } else {
                configuration?.invalidate()
            }
        } label: {
            Label("Translate to English", systemImage: "translate").fontWeight(.semibold)
        }
        .accessibilityIdentifier("entry-items-translate")
        .translationTask(configuration) { session in
            var list = ReceiptItems.decode(itemsText)
            let requests = list.enumerated().map {
                TranslationSession.Request(sourceText: $0.element.name, clientIdentifier: "\($0.offset)")
            }
            do {
                let answers = try await session.translations(from: requests)
                for a in answers { if let i = a.clientIdentifier.flatMap(Int.init), list.indices.contains(i) { list[i].english = a.targetText } }
                itemsText = ReceiptItems.encode(list)
            } catch {
                message = "Could not translate. Check that the language can be downloaded, then try again."
            }
        }
    }
}
