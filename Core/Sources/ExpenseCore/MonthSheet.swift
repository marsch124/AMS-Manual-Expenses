import Foundation

public struct SheetRow: Equatable, Sendable {
    public var date: Date
    public var title: String
    public var category: String
    public var consumer: String
    public var payment: String
    public var place: String
    public var tags: String
    public var amount: Double
    public var currency: String
    public var kronor: Double?   // nil = no rate known

    public init(date: Date, title: String, category: String, consumer: String,
                payment: String, place: String, tags: String,
                amount: Double, currency: String, kronor: Double?) {
        self.date = date; self.title = title; self.category = category; self.consumer = consumer
        self.payment = payment; self.place = place; self.tags = tags
        self.amount = amount; self.currency = currency; self.kronor = kronor
    }
}

public struct SheetCategory: Equatable, Sendable {
    public var name: String
    public var kronor: Double
    public init(name: String, kronor: Double) { self.name = name; self.kronor = kronor }
}

/// Builds the files of a monthly expense workbook (.xlsx package). Pure; no zip.
public enum MonthSheet {

    public static func parts(monthTitle: String, rows: [SheetRow], categories: [SheetCategory],
                             calendar: Calendar) -> [(path: String, data: Data)] {
        let list: [(String, String)] = [
            ("[Content_Types].xml", contentTypes),
            ("_rels/.rels", rootRels),
            ("xl/workbook.xml", workbook),
            ("xl/_rels/workbook.xml.rels", workbookRels),
            ("xl/styles.xml", styles),
            ("xl/worksheets/sheet1.xml", summarySheet(monthTitle: monthTitle, rows: rows, categories: categories)),
            ("xl/worksheets/sheet2.xml", expensesSheet(rows: rows, calendar: calendar)),
            ("xl/worksheets/_rels/sheet1.xml.rels", sheet1Rels),
            ("xl/drawings/drawing1.xml", drawing),
            ("xl/drawings/_rels/drawing1.xml.rels", drawingRels),
            ("xl/charts/chart1.xml", chart(categories: categories)),
        ]
        return list.map { (path: $0.0, data: Data($0.1.utf8)) }
    }

    // MARK: helpers

    static func escape(_ s: String) -> String {
        var out = ""
        for u in s.unicodeScalars {
            let v = u.value
            let valid = v == 0x9 || v == 0xA || v == 0xD || (v >= 0x20 && v <= 0xD7FF)
                || (v >= 0xE000 && v <= 0xFFFD && v != 0xFFFE && v != 0xFFFF) || v >= 0x10000
            guard valid else { continue }
            switch u {
            case "&": out += "&amp;"
            case "<": out += "&lt;"
            case ">": out += "&gt;"
            case "\"": out += "&quot;"
            case "'": out += "&apos;"
            default: out.unicodeScalars.append(u)
            }
        }
        return out
    }

    static func num(_ d: Double) -> String {
        guard d.isFinite else { return "0" }
        if d == d.rounded() && abs(d) < 1e15 { return String(Int64(d)) }
        return String(format: "%.10g", d)
    }

    static func text(_ ref: String, _ s: String, style: Int = 0) -> String {
        guard !s.isEmpty else { return style == 0 ? "" : "<c r=\"\(ref)\" s=\"\(style)\"/>" }
        let sp = (s.hasPrefix(" ") || s.hasSuffix(" ") || s.contains("\n")) ? " xml:space=\"preserve\"" : ""
        let st = style == 0 ? "" : " s=\"\(style)\""
        return "<c r=\"\(ref)\"\(st) t=\"inlineStr\"><is><t\(sp)>\(escape(s))</t></is></c>"
    }

    static func number(_ ref: String, _ v: Double, style: Int) -> String {
        "<c r=\"\(ref)\" s=\"\(style)\"><v>\(num(v))</v></c>"
    }

    static let header = "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n"
    static let ns = "xmlns=\"http://schemas.openxmlformats.org/spreadsheetml/2006/main\" xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\""

    /// (serial, timeFraction) of the local date/time in the calendar.
    static func serial(_ date: Date, _ calendar: Calendar) -> (Double, Double) {
        let c = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: date)
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        var e = DateComponents(); e.year = 1899; e.month = 12; e.day = 30
        var d = DateComponents(); d.year = c.year; d.month = c.month; d.day = c.day
        let a = utc.date(from: e)!, b = utc.date(from: d)!
        let days = (b.timeIntervalSince(a) / 86400).rounded()
        let secs = Double((c.hour ?? 0) * 3600 + (c.minute ?? 0) * 60 + (c.second ?? 0))
        return (days, secs / 86400)
    }

    // MARK: sheets

    static func summarySheet(monthTitle: String, rows: [SheetRow], categories: [SheetCategory]) -> String {
        let last = max(2, rows.count + 1)
        let total = rows.reduce(0.0) { $0 + ($1.kronor ?? 0) }
        let count = rows.filter { !$0.title.isEmpty }.count
        var x = header + "<worksheet \(ns)>"
        x += "<dimension ref=\"A1:C\(max(7, 6 + categories.count))\"/>"
        x += "<sheetViews><sheetView workbookViewId=\"0\" showGridLines=\"0\" tabSelected=\"1\"/></sheetViews>"
        x += "<sheetFormatPr defaultRowHeight=\"15\"/>"
        x += "<cols><col min=\"1\" max=\"1\" width=\"22\" customWidth=\"1\"/><col min=\"2\" max=\"3\" width=\"14\" customWidth=\"1\"/></cols>"
        x += "<sheetData>"
        x += "<row r=\"1\" ht=\"26\" customHeight=\"1\">\(text("A1", monthTitle, style: 1))</row>"
        x += "<row r=\"3\">\(text("A3", "Total (SEK)", style: 2))<c r=\"B3\" s=\"6\"><f>SUM(Expenses!K2:K\(last))</f><v>\(num(total))</v></c></row>"
        x += "<row r=\"4\">\(text("A4", "Expenses", style: 2))<c r=\"B4\"><f>COUNTA(Expenses!B2:B\(last))</f><v>\(count)</v></c></row>"
        x += "<row r=\"6\">\(text("A6", "Category", style: 3))\(text("B6", "Kronor", style: 3))\(text("C6", "Share", style: 3))</row>"
        if !categories.isEmpty {
            let first = 7, lastC = 6 + categories.count
            let sum = categories.reduce(0.0) { $0 + $1.kronor }
            for (i, c) in categories.enumerated() {
                let r = first + i
                let share = sum == 0 ? 0 : c.kronor / sum
                x += "<row r=\"\(r)\">\(text("A\(r)", c.name))\(number("B\(r)", c.kronor, style: 6))"
                x += "<c r=\"C\(r)\" s=\"7\"><f>IF(SUM($B$\(first):$B$\(lastC))=0,0,B\(r)/SUM($B$\(first):$B$\(lastC)))</f><v>\(num(share))</v></c></row>"
            }
        }
        x += "</sheetData><drawing r:id=\"rId1\"/></worksheet>"
        return x
    }

    static func expensesSheet(rows: [SheetRow], calendar: Calendar) -> String {
        let last = max(2, rows.count + 1)
        var x = header + "<worksheet \(ns)>"
        x += "<dimension ref=\"A1:K\(last)\"/>"
        x += "<sheetViews><sheetView workbookViewId=\"0\"><pane ySplit=\"1\" topLeftCell=\"A2\" activePane=\"bottomLeft\" state=\"frozen\"/><selection pane=\"bottomLeft\" activeCell=\"A2\" sqref=\"A2\"/></sheetView></sheetViews>"
        x += "<sheetFormatPr defaultRowHeight=\"15\"/>"
        let widths: [Double] = [12, 30, 16, 12, 14, 20, 18, 11, 9, 8, 11]
        x += "<cols>" + widths.enumerated().map { "<col min=\"\($0.offset + 1)\" max=\"\($0.offset + 1)\" width=\"\($0.element)\" customWidth=\"1\"/>" }.joined() + "</cols>"
        x += "<sheetData><row r=\"1\">"
        let heads = ["Date", "Description", "Category", "For", "Paid", "Place", "Tags", "Amount", "Currency", "Time", "Kronor"]
        for (i, h) in heads.enumerated() { x += text("\(letters[i])1", h, style: 3) }
        x += "</row>"
        for (i, row) in rows.enumerated() {
            let r = i + 2
            let (d, t) = serial(row.date, calendar)
            x += "<row r=\"\(r)\">"
            x += number("A\(r)", d, style: 4)
            x += text("B\(r)", row.title) + text("C\(r)", row.category) + text("D\(r)", row.consumer)
            x += text("E\(r)", row.payment) + text("F\(r)", row.place) + text("G\(r)", row.tags)
            x += number("H\(r)", row.amount, style: 6)
            x += text("I\(r)", row.currency)
            x += number("J\(r)", t, style: 5)
            if let k = row.kronor { x += number("K\(r)", k, style: 6) }
            x += "</row>"
        }
        x += "</sheetData><autoFilter ref=\"A1:K\(last)\"/></worksheet>"
        return x
    }

    static let letters = Array("ABCDEFGHIJK").map(String.init)

    // MARK: static parts

    static let contentTypes = header + """
    <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/><Override PartName="/xl/worksheets/sheet2.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/><Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/><Override PartName="/xl/drawings/drawing1.xml" ContentType="application/vnd.openxmlformats-officedocument.drawing+xml"/><Override PartName="/xl/charts/chart1.xml" ContentType="application/vnd.openxmlformats-officedocument.drawingml.chart+xml"/></Types>
    """

    static let rootRels = header + """
    <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>
    """

    static let workbook = header + """
    <workbook \(ns)><bookViews><workbookView activeTab="0"/></bookViews><sheets><sheet name="Summary" sheetId="1" r:id="rId1"/><sheet name="Expenses" sheetId="2" r:id="rId2"/></sheets><definedNames><definedName name="_xlnm._FilterDatabase" localSheetId="1" hidden="1">Expenses!$A$1:$K$1</definedName></definedNames></workbook>
    """

    static let workbookRels = header + """
    <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet2.xml"/><Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/></Relationships>
    """

    static let sheet1Rels = header + """
    <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/drawing" Target="../drawings/drawing1.xml"/></Relationships>
    """

    static let drawingRels = header + """
    <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/chart" Target="../charts/chart1.xml"/></Relationships>
    """

    // cellXfs: 0 default, 1 title, 2 bold, 3 header, 4 date, 5 time, 6 0.00, 7 percent
    static let styles = header + """
    <styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><numFmts count="2"><numFmt numFmtId="164" formatCode="yyyy\\-mm\\-dd"/><numFmt numFmtId="165" formatCode="hh:mm"/></numFmts><fonts count="3"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="18"/><name val="Calibri"/></font></fonts><fills count="3"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill><fill><patternFill patternType="solid"><fgColor rgb="FFE8E8EC"/><bgColor indexed="64"/></patternFill></fill></fills><borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders><cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs><cellXfs count="8"><xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/><xf numFmtId="0" fontId="2" fillId="0" borderId="0" xfId="0" applyFont="1"/><xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/><xf numFmtId="0" fontId="1" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1"/><xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/><xf numFmtId="165" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/><xf numFmtId="2" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/><xf numFmtId="10" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/></cellXfs><cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles></styleSheet>
    """

    static let drawing = header + """
    <xdr:wsDr xmlns:xdr="http://schemas.openxmlformats.org/drawingml/2006/spreadsheetDrawing" xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"><xdr:twoCellAnchor><xdr:from><xdr:col>4</xdr:col><xdr:colOff>0</xdr:colOff><xdr:row>1</xdr:row><xdr:rowOff>0</xdr:rowOff></xdr:from><xdr:to><xdr:col>13</xdr:col><xdr:colOff>0</xdr:colOff><xdr:row>20</xdr:row><xdr:rowOff>0</xdr:rowOff></xdr:to><xdr:graphicFrame macro=""><xdr:nvGraphicFramePr><xdr:cNvPr id="2" name="By category"/><xdr:cNvGraphicFramePr/></xdr:nvGraphicFramePr><xdr:xfrm><a:off x="0" y="0"/><a:ext cx="0" cy="0"/></xdr:xfrm><a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/chart"><c:chart xmlns:c="http://schemas.openxmlformats.org/drawingml/2006/chart" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" r:id="rId1"/></a:graphicData></a:graphic></xdr:graphicFrame><xdr:clientData/></xdr:twoCellAnchor></xdr:wsDr>
    """

    static func chart(categories: [SheetCategory]) -> String {
        let n = categories.count
        let lastRow = max(7, 6 + n)
        let cats = categories.enumerated().map { "<c:pt idx=\"\($0.offset)\"><c:v>\(escape($0.element.name))</c:v></c:pt>" }.joined()
        let vals = categories.enumerated().map { "<c:pt idx=\"\($0.offset)\"><c:v>\(num($0.element.kronor))</c:v></c:pt>" }.joined()
        return header + """
        <c:chartSpace xmlns:c="http://schemas.openxmlformats.org/drawingml/2006/chart" xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><c:roundedCorners val="0"/><c:chart><c:title><c:tx><c:rich><a:bodyPr/><a:p><a:r><a:rPr lang="en-US" sz="1400" b="1"/><a:t>By category</a:t></a:r></a:p></c:rich></c:tx><c:overlay val="0"/></c:title><c:autoTitleDeleted val="0"/><c:plotArea><c:layout/><c:barChart><c:barDir val="col"/><c:grouping val="clustered"/><c:varyColors val="0"/><c:ser><c:idx val="0"/><c:order val="0"/><c:tx><c:strRef><c:f>Summary!$B$6</c:f><c:strCache><c:ptCount val="1"/><c:pt idx="0"><c:v>Kronor</c:v></c:pt></c:strCache></c:strRef></c:tx><c:spPr><a:solidFill><a:srgbClr val="D2693A"/></a:solidFill></c:spPr><c:invertIfNegative val="0"/><c:cat><c:strRef><c:f>Summary!$A$7:$A$\(lastRow)</c:f><c:strCache><c:ptCount val="\(n)"/>\(cats)</c:strCache></c:strRef></c:cat><c:val><c:numRef><c:f>Summary!$B$7:$B$\(lastRow)</c:f><c:numCache><c:formatCode>General</c:formatCode><c:ptCount val="\(n)"/>\(vals)</c:numCache></c:numRef></c:val></c:ser><c:gapWidth val="80"/><c:axId val="111111111"/><c:axId val="222222222"/></c:barChart><c:catAx><c:axId val="111111111"/><c:scaling><c:orientation val="minMax"/></c:scaling><c:delete val="0"/><c:axPos val="b"/><c:numFmt formatCode="General" sourceLinked="0"/><c:majorTickMark val="none"/><c:minorTickMark val="none"/><c:tickLblPos val="nextTo"/><c:crossAx val="222222222"/><c:crosses val="autoZero"/><c:auto val="1"/><c:lblAlgn val="ctr"/><c:lblOffset val="100"/><c:noMultiLvlLbl val="0"/></c:catAx><c:valAx><c:axId val="222222222"/><c:scaling><c:orientation val="minMax"/></c:scaling><c:delete val="0"/><c:axPos val="l"/><c:majorGridlines/><c:numFmt formatCode="General" sourceLinked="0"/><c:majorTickMark val="none"/><c:minorTickMark val="none"/><c:tickLblPos val="nextTo"/><c:crossAx val="111111111"/><c:crosses val="autoZero"/><c:crossBetween val="between"/></c:valAx></c:plotArea><c:plotVisOnly val="1"/><c:dispBlanksAs val="gap"/></c:chart></c:chartSpace>
        """
    }
}
