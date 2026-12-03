import ExpenseCore
import UIKit
import Vision

/// 1.41 (his pick): reads the text of a receipt photo on the iPhone itself (Apple's Vision),
/// top line first. Nothing leaves the phone. `ReceiptParser` (Core) then finds shop, total and date.
enum ReceiptReader {
    static func lines(in data: Data) async -> [String] {
        guard let cg = UIImage(data: data)?.cgImage else { return [] }
        return await Task.detached(priority: .userInitiated) { () -> [String] in
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = false
            request.recognitionLanguages = ["en-US", "sv-SE", "de-DE"]
            do { try VNImageRequestHandler(cgImage: cg, options: [:]).perform([request]) } catch { return [] }
            let found = (request.results ?? []).compactMap { o -> (y: CGFloat, x: CGFloat, text: String)? in
                guard let text = o.topCandidates(1).first?.string else { return nil }
                return (o.boundingBox.midY, o.boundingBox.minX, text)
            }
            // Top to bottom; pieces on one row (a name and its price) are joined, left to right.
            var rows: [[(y: CGFloat, x: CGFloat, text: String)]] = []
            for item in found.sorted(by: { $0.y > $1.y }) {
                if let last = rows.last?.first, abs(last.y - item.y) < 0.012 { rows[rows.count - 1].append(item) }
                else { rows.append([item]) }
            }
            return rows.map { $0.sorted { $0.x < $1.x }.map(\.text).joined(separator: "  ") }
        }.value
    }
}

extension ReceiptReader {
    /// 1.42: what was read, in a line under the photo; or that nothing could be read.
    static func note(for guess: ReceiptGuess, currency: String) -> String {
        var said: [String] = []
        if let total = guess.total { said.append(total.formatted(.currency(code: guess.currency ?? currency))) }
        if let shop = guess.shop { said.append(shop) }
        if let date = guess.date { said.append(date.formatted(.dateTime.day().month(.abbreviated))) }
        return said.isEmpty
            ? "Could not read a total. Try a brighter, straighter photo."
            : "Read from the receipt: \(said.joined(separator: " · ")). Please check the amount."
    }
}
