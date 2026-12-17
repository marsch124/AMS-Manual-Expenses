import ExpenseCore
import PhotosUI
import SwiftUI
// The picture reading needs Xcode 27 (Swift 6.4): an older Xcode (GitHub's runners) builds the app
// without it, and the count page then says to add the notes and coins by hand.
#if canImport(FoundationModels) && compiler(>=6.4)
import FoundationModels
#endif

/// 1.53 (his ask): "count cash" — tap the wallet on the top line, take a photo of the money in
/// the pocket or purse, the iPhone counts it, and the wallet shows the sum. The photo is read by
/// Apple's own model on the iPhone; nothing leaves the phone, and the picture is not kept.
enum CashReader {
    enum Failure: Error { case notOnThisIPhone, nothingFound, failed }

    /// The pieces in the picture and the currency the model saw (empty if it could not tell).
    static func read(_ image: UIImage) async throws -> (pieces: [CashPiece], currency: String) {
        if ExpensesApp.uiTesting {
            return ([CashPiece(value: 20, count: 2), CashPiece(value: 5, count: 1), CashPiece(value: 1, count: 3)], "")
        }
        #if canImport(FoundationModels) && compiler(>=6.4)
        if #available(iOS 27.0, *) {
            guard let cg = smaller(image).cgImage else { throw Failure.failed }
            let model = SystemLanguageModel.default
            guard model.availability == .available, model.capabilities.contains(.vision) else {
                throw Failure.notOnThisIPhone
            }
            let session = LanguageModelSession(model: model, instructions: """
                You count money in photos. List every banknote and coin you can see, grouped by face value. \
                Count only real money; ignore cards, receipts and anything else. If you are unsure of a piece, leave it out.
                """)
            let prompt = Prompt {
                "Count the banknotes and coins in this photo."
                Attachment(cg)
            }
            let answer = try await session.respond(to: prompt, generating: SeenCash.self).content
            let pieces = CashCount.tidy(answer.pieces.map { CashPiece(value: $0.value, count: $0.count) })
            guard !pieces.isEmpty else { throw Failure.nothingFound }
            let code = answer.currency.uppercased().trimmingCharacters(in: .whitespaces)
            return (pieces, Locale.commonISOCurrencyCodes.contains(code) ? code : "")
        }
        #endif
        throw Failure.notOnThisIPhone
    }

    /// The photo upright and at most 1600 points on its long side: the camera's full size is slow and heavy.
    static func smaller(_ image: UIImage) -> UIImage {
        let long = max(image.size.width, image.size.height)
        let scale = long > 1600 ? 1600 / long : 1
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
    }
}

#if canImport(FoundationModels) && compiler(>=6.4)
@available(iOS 27.0, *)
@Generable
struct SeenCash {
    @Guide(description: "The three-letter currency code of the money, for example EUR or SEK. Empty if you cannot tell.")
    var currency: String
    @Guide(description: "One entry per face value seen")
    var pieces: [SeenPiece]
}

@available(iOS 27.0, *)
@Generable
struct SeenPiece {
    @Guide(description: "The face value printed on one note or coin, for example 20 or 0.5")
    var value: Double
    @Guide(description: "How many notes or coins of this value are in the photo")
    var count: Int
}
#endif

/// The small wallet on the top line with what is left inside. Tap = count again.
/// 1.54 (his ask): its bottom edge is a thin line — full = all of the last count is still there,
/// shorter as cash expenses are logged after it.
struct WalletBadge: View {
    let text: String?
    /// Left ÷ counted, 0…1; nil before the first count.
    var share: Double? = nil
    /// 1.55: more spent than counted — orange, and the word "Count" instead of the sum.
    var overspent = false
    /// A deep orange, dark enough for white letters by day and by night.
    static let deepOrange = Color(red: 0.78, green: 0.36, blue: 0.0)

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "wallet.bifold")
                .font(.system(size: 13, weight: .semibold))
            if overspent {
                Text("Count")
                    .font(.footnote.weight(.bold))
                    .lineLimit(1)
            } else if let text {
                Text(text)
                    .font(.footnote.weight(.bold))
                    .monospacedDigit()
                    .lineLimit(1)
            }
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 7)
        .frame(minHeight: 26)
        .background(RoundedRectangle(cornerRadius: 7).fill(overspent ? Self.deepOrange : Color.brown))
        .overlay(alignment: .bottomLeading) {
            if let share, !overspent {
                GeometryReader { geo in
                    Capsule()
                        .fill(Color.white.opacity(0.3))
                        .frame(width: geo.size.width - 10, height: 2)
                        .offset(x: 5, y: geo.size.height - 4)
                    Capsule()
                        .fill(Color.white.opacity(0.9))
                        .frame(width: max(0, (geo.size.width - 10) * share), height: 2)
                        .offset(x: 5, y: geo.size.height - 4)
                }
                .accessibilityHidden(true)
            }
        }
        .fixedSize()
    }
}

/// What the count found: each kind of note or coin with a − / + to correct it, the sum, Cancel and Save.
struct CashCountSheet: View {
    @Environment(\.dismiss) private var dismiss
    let image: UIImage
    let fallbackCurrency: String
    let onSave: (Double, String) -> Void

    @State private var pieces: [CashPiece] = []
    @State private var currency = ""
    @State private var reading = true
    @State private var message: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 12) {
                        Image(uiImage: image)
                            .resizable().scaledToFill()
                            .frame(width: 64, height: 64)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        if reading {
                            ProgressView().controlSize(.small)
                            Text("Counting the money…").foregroundStyle(.secondary)
                        } else {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("In the photo").font(.footnote).foregroundStyle(.secondary)
                                Text("\(CashCount.short(CashCount.total(pieces))) \(currency)")
                                    .font(.title2.weight(.bold)).monospacedDigit()
                                    .accessibilityIdentifier("cash-total")
                            }
                        }
                    }
                    if let message {
                        Text(message).font(.footnote).foregroundStyle(.orange)
                            .accessibilityIdentifier("cash-message")
                    }
                }
                if !reading {
                    Section {
                        ForEach(pieces.indices, id: \.self) { i in
                            Stepper(value: $pieces[i].count, in: 0...CashCount.maxCount) {
                                Text("\(CashCount.short(pieces[i].value)) \(currency) × \(pieces[i].count)")
                                    .monospacedDigit()
                            }
                            .accessibilityIdentifier("cash-piece-\(i)")
                        }
                        Menu {
                            ForEach(Self.values, id: \.self) { v in
                                Button("\(CashCount.short(v)) \(currency)") { add(v) }
                            }
                        } label: {
                            Label("Add a note or coin", systemImage: "plus")
                        }
                        .accessibilityIdentifier("cash-add")
                    } header: {
                        Text("Notes and coins")
                    } footer: {
                        Text("Tap − or + where the count is wrong. The photo is read on this iPhone and not kept. Later cash expenses come off the wallet; press and hold it for the details.")
                    }
                }
            }
            .navigationTitle("Count cash")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.accessibilityIdentifier("cash-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(CashCount.total(pieces), currency)
                        dismiss()
                    }
                    .disabled(reading)
                    .accessibilityIdentifier("cash-save")
                }
            }
            .task { await read() }
        }
    }

    /// Notes and coins to add by hand, common across the currencies he uses.
    static let values: [Double] = [1000, 500, 200, 100, 50, 20, 10, 5, 2, 1, 0.5, 0.2, 0.1]

    private func add(_ value: Double) {
        if let i = pieces.firstIndex(where: { $0.value == value }) { pieces[i].count += 1 }
        else { pieces = CashCount.tidy(pieces + [CashPiece(value: value, count: 1)]) }
    }

    private func read() async {
        currency = fallbackCurrency
        do {
            let found = try await CashReader.read(image)
            pieces = found.pieces
            if !found.currency.isEmpty { currency = found.currency }
        } catch is CancellationError {
            return
        } catch CashReader.Failure.notOnThisIPhone {
            message = "This iPhone cannot read the photo (it needs Apple Intelligence turned on). Add the notes and coins by hand below."
        } catch CashReader.Failure.nothingFound {
            message = "No money found in the photo. Try again with the notes spread out, or add them by hand below."
        } catch {
            message = "Could not count the photo. Add the notes and coins by hand below, or tap Cancel and try again."
        }
        reading = false
    }
}

/// 1.55 (his yes): put cash into the wallet without a photo — after a cash machine, or change back.
struct CashOutSheet: View {
    @Environment(\.dismiss) private var dismiss
    let currency: String
    let onAdd: (Double) -> Void
    @State private var text = ""
    @FocusState private var focused: Bool

    private var amount: Double { Budget.parse(text) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Text("Amount")
                        TextField("0", text: $text)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .focused($focused)
                            .accessibilityIdentifier("cashout-amount")
                        Text(currency).foregroundStyle(.secondary)
                    }
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        if !text.isEmpty && (amount <= 0 || amount > CashCount.maxValue) {
                            Text("Type an amount above 0, for example 500 or 12,50.")
                                .foregroundStyle(.orange)
                                .accessibilityIdentifier("cashout-hint")
                        }
                        Text("Added to what is in the wallet now. Use it after a cash machine. To start from a real count, use Count again.")
                    }
                }
            }
            .navigationTitle("Cash out")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }.accessibilityIdentifier("cashout-cancel")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") { onAdd(amount); dismiss() }
                        .disabled(amount <= 0 || amount > CashCount.maxValue)
                        .accessibilityIdentifier("cashout-add")
                }
            }
            // A sheet that has just opened often drops an early focus: ask again a moment later.
            .task {
                try? await Task.sleep(for: .milliseconds(450))
                focused = true
            }
        }
        .presentationDetents([.medium])
    }
}
