import ExpenseCore
import SwiftData
import SwiftUI
import UIKit

/// 1.19: the monthly report — a short preview and a PDF to share.
struct ReportScreen: View {
    @Query(sort: \Expense.date) private var expenses: [Expense]
    @EnvironmentObject private var rates: ExchangeRates
    @State private var choice: Choice = .thisMonth
    @State private var pdfURL: URL?
    /// 1.41 (his pick): the same month as an Excel sheet.
    @State private var xlsxURL: URL?
    /// 1.46 (draft): hand the month over to AMS Finance Steward.
    @State private var choosingFolder = false
    @ObservedObject private var sender = StewardSender.shared

    enum Choice: String, CaseIterable, Identifiable {
        case thisMonth = "This month", lastMonth = "Last month"
        var id: String { rawValue }
        var period: Statistics.Period { self == .thisMonth ? .thisMonth : .lastMonth }
    }

    private var calendar: Calendar { .current }
    private var report: MonthReport {
        MonthReport.make(expenses.map(\.spend), period: choice.period, now: Date(),
                         rates: rates.table, calendar: calendar)
    }

    /// Changes whenever the month or any shown number changes, so the file is rewritten.
    private var fileKey: String {
        let r = report
        return "\(choice.rawValue)|\(r.count)|\(r.total.kronor)|\(expenses.map { "\($0.date.timeIntervalSince1970)\($0.amount)\($0.title)\($0.category)\($0.consumer)\($0.visitedPlace)" }.joined())"
    }

    var body: some View {
        let r = report
        VStack(spacing: 0) {
            Picker("Month", selection: $choice) {
                ForEach(Choice.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("report-month")
            .padding(.horizontal)
            .padding(.vertical, 8)

            List {
                Group {
                if r.count == 0 {
                    Text("Nothing was logged in this month.")
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("report-empty")
                } else {
                    Section {
                        Text(Self.title(r.interval.start, calendar: calendar))
                            .font(.headline)
                        Text(Money.text(r.total))
                            .font(.largeTitle.weight(.semibold))
                            .monospacedDigit()
                        Text(r.count == 1 ? "1 expense" : "\(r.count) expenses")
                            .foregroundStyle(.secondary)
                        // 1.40 (his pick): the month as one bar in the category colours.
                        StackedBar(colours: r.categories.map { categoryColour($0.name) }, shares: r.shares)
                            .accessibilityIdentifier("report-stacked-bar")
                    }
                    Section("By category") {
                        ForEach(Array(r.categories.enumerated()), id: \.element.id) { index, c in
                            HStack(spacing: 8) {
                                CategoryIcon(name: c.name, size: 24)
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack {
                                        Text(c.name.isEmpty ? "No category" : c.name)
                                        Spacer()
                                        Text("\(c.count)× · \(Money.kronor(c.kronor))")
                                            .monospacedDigit()
                                            .foregroundStyle(.secondary)
                                    }
                                    HStack(spacing: 6) {
                                        StackedBar(colours: [categoryColour(c.name)], shares: [r.shares[index]], track: true)
                                        Text(MonthReport.percentText(r.shares[index]))
                                            .font(.caption.monospacedDigit())
                                            .foregroundStyle(.secondary)
                                            .frame(width: 40, alignment: .trailing)
                                    }
                                }
                            }
                            .accessibilityIdentifier("report-category-\(index)")
                        }
                    }
                }
                }
                .tightRows()
            }
            .tightList()

            if r.count > 0, let url = pdfURL {
                if let result = sender.result, result.month == monthKey {
                    Text(result.line)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                        .accessibilityIdentifier("report-steward-sent")
                }
                Button { sendToSteward() } label: {
                    Label(sender.sending ? "Sending…" : "Send to Steward", systemImage: "paperplane")
                        .frame(maxWidth: .infinity)
                }
                // Blocked while sending, but not greyed: the word says what is going on.
                .allowsHitTesting(!sender.sending)
                .buttonStyle(.borderedProminent)
                .tint(.indigo)
                .controlSize(.large)
                .padding(.horizontal)
                .accessibilityIdentifier("report-send-steward")
                HStack(spacing: 10) {
                    ShareLink(item: url) {
                        Label("Share PDF", systemImage: "doc.richtext").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    // 1.63: the orange-brown of the PDF's own band, so it does not look like the green Excel button beside it.
                    .tint(Looks.pdf)
                    .controlSize(.large)
                    .accessibilityIdentifier("report-share")
                    if let sheet = xlsxURL {
                        ShareLink(item: sheet) {
                            Label("Share Excel sheet", systemImage: "tablecells").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.green)
                        .controlSize(.large)
                        .accessibilityIdentifier("report-share-excel")
                    }
                }
                .padding()
            }
        }
        .navigationTitle("Monthly report")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: fileKey) { writeFile() }
        .onChange(of: choice) { _, _ in sender.result = nil }
        .onDisappear { sender.result = nil }
        .fileImporter(isPresented: $choosingFolder, allowedContentTypes: [.folder]) { result in
            if case .success(let url) = result { StewardFolder.save(url); sendToSteward() }
        }
    }

    private var monthKey: String {
        let comps = calendar.dateComponents([.year, .month], from: report.interval.start)
        return StewardHandover.monthKey(year: comps.year ?? 0, month: comps.month ?? 0)
    }

    /// 1.46: the month shown, as one JSON file (1.57: and its photos) in the chosen folder (see docs/spec.md).
    private func sendToSteward() {
        guard StewardFolder.resolve() != nil else { choosingFolder = true; return }
        let c = calendar
        let comps = c.dateComponents([.year, .month], from: report.interval.start)
        guard let year = comps.year, let month = comps.month else { return }
        let name = Self.title(report.interval.start, calendar: c).components(separatedBy: " ").first ?? ""
        sender.send(year: year, month: month, monthName: name, expenses: expenses) {
            rates.table.kronor($0.spend, calendar: c)
        }
    }

    @AppStorage(Looks.iconsKey) private var iconsText = ""
    private func categoryColour(_ name: String) -> Color {
        Looks.color(CategoryLooks.look(for: name, custom: CategoryLooks.decode(iconsText)).color)
    }

    private func writeFile() {
        let r = report
        guard r.count > 0 else { pdfURL = nil; xlsxURL = nil; return }
        let c = calendar
        let comps = c.dateComponents([.year, .month], from: r.interval.start)
        let name = String(format: "AMS Manual Expenses %04d-%02d.pdf", comps.year ?? 0, comps.month ?? 0)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
        let data = ReportPDF.data(report: r, expenses: Array(expenses), calendar: c)
        do {
            try data.write(to: url, options: .atomic)
            pdfURL = url
        } catch {
            pdfURL = nil
        }
        // 1.41: the Excel sheet of the same month (every expense, and the month by category with a chart).
        let sheetName = String(format: "AMS Manual Expenses %04d-%02d.xlsx", comps.year ?? 0, comps.month ?? 0)
        let sheetURL = FileManager.default.temporaryDirectory.appendingPathComponent(sheetName)
        let inMonth = expenses.filter { $0.date >= r.interval.start && $0.date < r.interval.end }.sorted { $0.date < $1.date }
        var rows: [SheetRow] = []
        for e in inMonth {
            let kronor: Double? = rates.table.kronor(e.spend, calendar: c)
            rows.append(SheetRow(date: e.date, title: e.title, category: e.category, consumer: e.consumer,
                                 payment: e.paidBy.rawValue, place: e.visitedPlace, tags: Tags.shown(e.tags),
                                 amount: e.amount, currency: e.currency, kronor: kronor))
        }
        var cats: [SheetCategory] = []
        for cat in r.categories { cats.append(SheetCategory(name: cat.name.isEmpty ? "No category" : cat.name, kronor: cat.kronor)) }
        let parts = MonthSheet.parts(monthTitle: Self.title(r.interval.start, calendar: c), rows: rows, categories: cats, calendar: c)
        var entries: [(path: String, data: Data)] = []
        for part in parts { entries.append((part.path, part.data)) }
        do {
            try ZipArchive.data(entries: entries).write(to: sheetURL, options: .atomic)
            xlsxURL = sheetURL
        } catch {
            xlsxURL = nil
        }
    }

    static func title(_ date: Date, calendar: Calendar) -> String {
        let f = DateFormatter()
        f.calendar = calendar
        f.timeZone = calendar.timeZone
        f.locale = Locale(identifier: "en_US")
        f.dateFormat = "LLLL yyyy"
        return f.string(from: date)
    }
}

/// 1.40: a rounded bar split in colours by share (or one colour on a light track for a single share).
struct StackedBar: View {
    let colours: [Color]
    let shares: [Double]
    var track = false

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                if track { Capsule().fill(Color.secondary.opacity(0.15)) }
                HStack(spacing: 0) {
                    ForEach(Array(shares.enumerated()), id: \.offset) { index, share in
                        Rectangle()
                            .fill(colours[index])
                            .frame(width: geo.size.width * CGFloat(min(max(share, 0), 1)))
                    }
                }
                .clipShape(Capsule())
            }
        }
        .frame(height: track ? 6 : 12)
        .accessibilityHidden(true)
    }
}

/// The A4 page drawing: white page, an orange-brown band on the first page, category colours (1.40), margins 40.
enum ReportPDF {
    private static let pageSize = CGRect(x: 0, y: 0, width: 595, height: 842)
    private static let margin: CGFloat = 40

    static func data(report: MonthReport, expenses: [Expense], calendar: Calendar) -> Data {
        let rows = expenses
            .filter { $0.date >= report.interval.start && $0.date < report.interval.end }
            .sorted { $0.date < $1.date }

        let dayFormat = DateFormatter()
        dayFormat.calendar = calendar; dayFormat.timeZone = calendar.timeZone
        dayFormat.locale = Locale(identifier: "en_US"); dayFormat.dateFormat = "d MMM"
        let timeFormat = DateFormatter()
        timeFormat.calendar = calendar; timeFormat.timeZone = calendar.timeZone
        timeFormat.locale = Locale(identifier: "en_US_POSIX"); timeFormat.dateFormat = "HH:mm"

        func attrs(_ size: CGFloat, bold: Bool = false, align: NSTextAlignment = .left,
                   truncate: Bool = true, color: UIColor = .black) -> [NSAttributedString.Key: Any] {
            let p = NSMutableParagraphStyle()
            p.alignment = align
            p.lineBreakMode = truncate ? .byTruncatingTail : .byWordWrapping
            return [.font: bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size),
                    .foregroundColor: color, .paragraphStyle: p]
        }

        // 1.40: the colours — the app icon's orange-brown, each category's own colour, each "for" label's colour.
        let brand = UIColor(red: 0.824, green: 0.412, blue: 0.227, alpha: 1)
        let custom = CategoryLooks.decode(UserDefaults.standard.string(forKey: Looks.iconsKey) ?? "")
        func categoryColour(_ name: String) -> UIColor {
            UIColor(Looks.color(CategoryLooks.look(for: name, custom: custom).color))
        }

        let width = pageSize.width - 2 * margin
        let bottom = pageSize.height - margin - 14
        var page = 0
        var y = margin

        let renderer = UIGraphicsPDFRenderer(bounds: pageSize)
        return renderer.pdfData { ctx in
            func newPage() {
                ctx.beginPage()
                page += 1
                y = margin
                ("Page \(page)" as NSString).draw(
                    in: CGRect(x: margin, y: pageSize.height - margin, width: width, height: 14),
                    withAttributes: attrs(9, align: .center))
            }
            func text(_ s: String, _ x: CGFloat, _ w: CGFloat, _ a: [NSAttributedString.Key: Any]) {
                (s as NSString).draw(in: CGRect(x: x, y: y, width: w, height: 16), withAttributes: a)
            }
            func line(_ s: String, size: CGFloat, bold: Bool = false, gap: CGFloat) {
                if y + size + 4 > bottom { newPage() }
                text(s, margin, width, attrs(size, bold: bold))
                y += size + 4 + gap
            }

            func fill(_ color: UIColor, _ rect: CGRect, radius: CGFloat = 0) {
                color.setFill()
                UIBezierPath(roundedRect: rect, cornerRadius: radius).fill()
            }

            newPage()
            // The band on the first page: title and total in white.
            fill(brand, CGRect(x: 0, y: 0, width: pageSize.width, height: 84))
            ("AMS Manual Expenses — " + ReportScreen.title(report.interval.start, calendar: calendar) as NSString)
                .draw(in: CGRect(x: margin, y: 22, width: width, height: 28),
                      withAttributes: attrs(22, bold: true, color: .white))
            ("Total \(totalText(report.total)) · \(report.count == 1 ? "1 expense" : "\(report.count) expenses")" as NSString)
                .draw(in: CGRect(x: margin, y: 52, width: width, height: 18),
                      withAttributes: attrs(13, color: .white))
            y = 106

            // The month as one bar in the category colours.
            let shares = report.shares
            fill(UIColor(white: 0.92, alpha: 1), CGRect(x: margin, y: y, width: width, height: 14), radius: 7)
            ctx.cgContext.saveGState()
            UIBezierPath(roundedRect: CGRect(x: margin, y: y, width: width, height: 14), cornerRadius: 7).addClip()
            var x = margin
            for (index, c) in report.categories.enumerated() {
                let w = width * CGFloat(shares[index])
                fill(categoryColour(c.name), CGRect(x: x, y: y, width: w, height: 14))
                x += w
            }
            ctx.cgContext.restoreGState()
            y += 30

            line("By category", size: 15, bold: true, gap: 4)
            for (index, c) in report.categories.enumerated() {
                if y + 16 > bottom { newPage() }
                let colour = categoryColour(c.name)
                fill(colour, CGRect(x: margin, y: y + 3, width: 9, height: 9), radius: 4.5)
                text(c.name.isEmpty ? "No category" : c.name, margin + 16, 150, attrs(11))
                fill(UIColor(white: 0.92, alpha: 1), CGRect(x: margin + 176, y: y + 5, width: 150, height: 6), radius: 3)
                fill(colour, CGRect(x: margin + 176, y: y + 5, width: max(0, 150 * CGFloat(shares[index])), height: 6), radius: 3)
                text("\(c.count)×", margin + 332, 36, attrs(11, align: .right))
                text(MonthReport.percentText(shares[index]), margin + 372, 40, attrs(11, align: .right, color: .darkGray))
                text(Money.kronor(c.kronor), margin + 420, width - 420, attrs(11, bold: true, align: .right))
                y += 16
            }
            y += 12

            line("Every expense", size: 15, bold: true, gap: 4)
            // Columns: date 40, time 34, description 130, category 80, for 50, place 90, amount 91.
            let xs: [CGFloat] = [0, 40, 78, 210, 292, 344, 436].map { margin + $0 }
            let ws: [CGFloat] = [38, 34, 128, 78, 48, 88, width - 436]
            for e in rows {
                if y + 16 > bottom { newPage() }
                let small = attrs(10)
                text(dayFormat.string(from: e.date), xs[0], ws[0], small)
                text(timeFormat.string(from: e.date), xs[1], ws[1], small)
                text(e.title, xs[2], ws[2], small)
                if !e.category.isEmpty {
                    fill(categoryColour(e.category), CGRect(x: xs[3], y: y + 3, width: 7, height: 7), radius: 3.5)
                }
                text(e.category, xs[3] + 10, ws[3] - 10, small)
                if !e.consumer.isEmpty {
                    let look = Looks.consumer(e.consumer)
                    fill(UIColor(look.fill), CGRect(x: xs[4], y: y + 1, width: ws[4], height: 12), radius: 6)
                    (e.consumer as NSString).draw(in: CGRect(x: xs[4], y: y + 2, width: ws[4], height: 12),
                                                  withAttributes: attrs(8, bold: true, align: .center, color: UIColor(look.text)))
                }
                text(e.visitedPlace, xs[5], ws[5], small)
                text(e.amount.formatted(.currency(code: e.currency)), xs[6], ws[6], attrs(10, align: .right))
                y += 15
            }
        }
    }

    private static func totalText(_ total: KronorTotal) -> String {
        var t = Money.text(total)
        t = t.replacingOccurrences(of: "\u{00A0}", with: " ")
        return t
    }
}
