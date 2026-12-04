import Foundation

/// 1.45 (his ask): the items on a receipt — a name and a price per line — read from the same
/// text lines as `ReceiptParser`. Every line is a guess that he checks; a name may carry its English translation.
public struct ReceiptItem: Equatable, Sendable {
    public var name: String
    public var price: Double
    /// "" until translated.
    public var english: String
    public init(name: String, price: Double, english: String = "") {
        self.name = name; self.price = price; self.english = english
    }
}

public enum ReceiptItems {
    /// A line with one of these words is never an item (totals, tax, payment, shop details).
    private static let notItems = ["total", "totalt", "summa", "att betala", "belopp", "moms", "vat", "mwst", "tax",
                                   "kort", "card", "visa", "mastercard", "kontant", "cash", "växel", "vaxel", "change",
                                   "tel", "org", "www", "http", "datum", "date", "kvitto", "receipt", "subtotal",
                                   "gesamt", "betrag", "rückgeld", "to pay", "amount", "balance", "avrundning", "öresavrundning",
                                   "mottaget", "tendered", "kassa", "butik", "tack", "thank"]

    /// `lines` in reading order. Items are the lines that end in a price and start with a name.
    public static func parse(lines: [String]) -> [ReceiptItem] {
        var out: [ReceiptItem] = []
        for raw in lines {
            let line = raw.trimmingCharacters(in: .whitespaces)
            let lower = line.lowercased()
            if line.isEmpty || notItems.contains(where: { lower.contains($0) }) { continue }
            let prices = ReceiptParser.amounts(in: line)
            guard let price = prices.last, price > 0 else { continue }
            // The name: everything before the first amount, without the quantity and the trailing symbols.
            guard let amountRange = firstAmountRange(in: line) else { continue }
            var name = String(line[..<amountRange.lowerBound])
            name = name.replacingOccurrences(of: #"^\s*\d+\s*[x×*]?\s+"#, with: "", options: .regularExpression)
            name = name.trimmingCharacters(in: CharacterSet(charactersIn: " \t*-–:.,x×@"))
            if name.filter({ $0.isLetter }).count < 2 { continue }
            out.append(ReceiptItem(name: name, price: price))
        }
        return out
    }

    private static func firstAmountRange(in line: String) -> Range<String.Index>? {
        let pattern = #"(?<![\d.,])(\d{1,3}(?:[ .,]\d{3})*[.,]\d{2}|\d+[.,]\d{2})(?![\d])"#
        return line.range(of: pattern, options: .regularExpression)
    }

    /// One item per line: name, price, English — separated by a tab (a name never has one).
    public static func encode(_ items: [ReceiptItem]) -> String {
        items.map { "\($0.name.replacingOccurrences(of: "\t", with: " "))\t\($0.price)\t\($0.english.replacingOccurrences(of: "\t", with: " "))" }
            .joined(separator: "\n")
    }

    public static func decode(_ text: String) -> [ReceiptItem] {
        text.split(separator: "\n", omittingEmptySubsequences: true).compactMap { line in
            let parts = line.split(separator: "\t", maxSplits: 2, omittingEmptySubsequences: false).map(String.init)
            guard parts.count >= 2, let price = Double(parts[1]) else { return nil }
            return ReceiptItem(name: parts[0], price: price, english: parts.count > 2 ? parts[2] : "")
        }
    }
}
