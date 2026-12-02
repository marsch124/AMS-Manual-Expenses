import Foundation

/// 1.41 (his pick): what could be read from a receipt photo. Every part is a guess that he checks.
public struct ReceiptGuess: Equatable, Sendable {
    public var shop: String?
    public var total: Double?
    public var currency: String?
    public var date: Date?
    public init(shop: String? = nil, total: Double? = nil, currency: String? = nil, date: Date? = nil) {
        self.shop = shop; self.total = total; self.currency = currency; self.date = date
    }
}

public enum ReceiptParser {
    private static let totalWords = ["att betala", "totalt", "total", "summa", "belopp", "amount due", "to pay", "gesamt",
                                     "betrag", "importe", "balance due", "sum"]
    private static let skipShop = ["kvitto", "receipt", "org", "tel", "www", "http", "moms", "vat", "kort", "datum", "date"]

    /// `lines` are the text lines in reading order (top first).
    public static func parse(lines: [String], now: Date, calendar: Calendar) -> ReceiptGuess {
        var guess = ReceiptGuess()
        let all = lines.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        let joined = all.joined(separator: "\n").lowercased()

        // Currency.
        if joined.contains("eur") || joined.contains("€") { guess.currency = "EUR" }
        else if joined.contains("sek") || joined.contains(" kr") || joined.contains(":-") { guess.currency = "SEK" }
        else if joined.contains("usd") || joined.contains("$") { guess.currency = "USD" }

        // Total: the biggest amount on a line that talks about a total; else the biggest amount with decimals.
        var onTotalLines: [Double] = []
        var withDecimals: [Double] = []
        for line in all {
            let amounts = amounts(in: line)
            let lower = line.lowercased()
            if totalWords.contains(where: { lower.contains($0) }) && !lower.contains("moms") && !lower.contains("vat") {
                onTotalLines.append(contentsOf: amounts)
            }
            withDecimals.append(contentsOf: amounts)
        }
        guess.total = onTotalLines.max() ?? withDecimals.max()

        // Date.
        for line in all { if let d = date(in: line, now: now, calendar: calendar) { guess.date = d; break } }

        // Shop: the first line that looks like a name.
        for line in all.prefix(6) {
            let lower = line.lowercased()
            let letters = line.filter { $0.isLetter }.count
            if letters >= 3, letters * 2 >= line.count, !skipShop.contains(where: { lower.contains($0) }) {
                guess.shop = line.capitalizedIfShouting
                break
            }
        }
        return guess
    }

    /// Amounts written with two decimals: "249,00", "1 234,50", "1,234.50", "12.5" is NOT taken (one decimal).
    static func amounts(in line: String) -> [Double] {
        let pattern = #"(?<![\d.,])(\d{1,3}(?:[ .,]\d{3})*[.,]\d{2}|\d+[.,]\d{2})(?![\d])"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let ns = line as NSString
        return regex.matches(in: line, range: NSRange(location: 0, length: ns.length)).compactMap { m in
            var text = ns.substring(with: m.range(at: 1))
            // The last . or , starts the decimals; the others group thousands.
            guard let sep = text.lastIndex(where: { $0 == "." || $0 == "," }) else { return nil }
            let decimals = String(text[text.index(after: sep)...])
            text = String(text[..<sep]).filter { $0.isNumber }
            return Double("\(text).\(decimals)")
        }
    }

    /// yyyy-mm-dd, dd/mm/yyyy, dd.mm.yyyy, dd-mm-yyyy, yy-mm-dd; a date in the future is not believed.
    static func date(in line: String, now: Date, calendar: Calendar) -> Date? {
        let patterns: [(String, (Int, Int, Int) -> (Int, Int, Int))] = [
            (#"(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})"#, { ($0, $1, $2) }),
            (#"(\d{1,2})[-/.](\d{1,2})[-/.](\d{4})"#, { ($2, $1, $0) }),
            (#"(?<!\d)(\d{2})-(\d{2})-(\d{2})(?!\d)"#, { (2000 + $0, $1, $2) }),
        ]
        for (pattern, order) in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern),
                  let m = regex.firstMatch(in: line, range: NSRange(location: 0, length: (line as NSString).length)) else { continue }
            let n = (1...3).compactMap { Int((line as NSString).substring(with: m.range(at: $0))) }
            guard n.count == 3 else { continue }
            let (y, mo, d) = order(n[0], n[1], n[2])
            guard (2000...2100).contains(y), (1...12).contains(mo), (1...31).contains(d),
                  let date = calendar.date(from: DateComponents(year: y, month: mo, day: d, hour: 12)),
                  date <= now.addingTimeInterval(86_400) else { continue }
            return date
        }
        return nil
    }
}

private extension String {
    /// "COOP KONSUM" → "Coop Konsum"; mixed case is left as it is.
    var capitalizedIfShouting: String { self == uppercased() ? capitalized : self }
}
