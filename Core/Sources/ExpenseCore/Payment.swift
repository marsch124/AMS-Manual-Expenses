/// 1.36 (his ask): how an expense was paid. Stored as plain text on the expense;
/// "" (every expense from before 1.36) counts as cash, the usual way.
public enum Payment: String, CaseIterable, Sendable {
    case cash = "Cash"
    case card = "Card"

    /// A new expense starts with cash.
    public static let initial = Payment.cash

    /// The stored text read back: only "Card" is card, anything else is cash.
    public init(stored: String) {
        self = stored.trimmingCharacters(in: .whitespaces).lowercased() == "card" ? .card : .cash
    }
}
