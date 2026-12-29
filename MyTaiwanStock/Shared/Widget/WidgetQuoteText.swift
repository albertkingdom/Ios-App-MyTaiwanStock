//
//  WidgetQuoteText.swift
//  MyTaiwanStock
//
//  Compiled into the app (for tests) and the widget extension, so it only depends on Foundation.
//

import Foundation

/// The texts a widget shows for one stock. The Lock Screen has no colors, so a mark shows the direction.
struct WidgetQuoteText: Hashable {
    enum Direction: String {
        case up = "▲"
        case down = "▼"
        case flat = ""
    }

    let code: String
    let name: String
    let price: String
    /// Without a sign; "-" when there is nothing to compare with.
    let change: String
    /// Without a sign; empty when there is nothing to compare with.
    let percent: String
    let direction: Direction
    /// The quote's own date and time ("20261229", "10:20:05"), or nil when they cannot be read.
    private let quotedAt: QuotedAt?

    private struct QuotedAt: Hashable, Comparable {
        let date: String
        let time: String
        static func < (lhs: Self, rhs: Self) -> Bool { (lhs.date, lhs.time) < (rhs.date, rhs.time) }
    }

    init(code: String, name: String, stored: StoredWidgetQuote?) {
        self.code = code
        let quote = stored?.quote
        self.name = quote.map(\.shortName).flatMap { $0.isEmpty ? nil : $0 } ?? name
        self.quotedAt = quote.flatMap { Self.quotedAt(date: $0.date, time: $0.time) }

        let current = quote.flatMap { Self.positive($0.current) }
        let reference = quote.flatMap { Self.positive($0.yesterDayPrice) }
        guard let quote, current != nil, reference != nil else {
            price = (current ?? reference).map { String(format: "%.2f", $0) } ?? "-"
            change = "-"
            percent = ""
            direction = .flat
            return
        }
        // The same numbers as in the stock list.
        let cell = StockCellViewModel(stock: quote, priceDiffInPercentage: .Digit)
        price = cell.stockPrice
        change = cell.stockPriceDiff.replacingOccurrences(of: "-", with: "")
        percent = cell.stockPriceDiffPercent.replacingOccurrences(of: "-", with: "")
        // An estimated price can differ by less than the displayed digits ("-0.00").
        let shown = Float(cell.stockPriceDiff) ?? 0
        direction = shown > 0 ? .up : shown < 0 ? .down : .flat
    }

    var title: String { name.isEmpty ? code : "\(code) \(name)" }
    var changeWithMark: String { direction.rawValue + change }

    /// The third line of the rectangular style, e.g. "▲55.00 2.663% 收盤".
    func detail(on day: Date) -> String {
        [changeWithMark, percent, timeText(on: day)].filter { !$0.isEmpty }.joined(separator: " ")
    }

    var inline: String {
        "\(code) \(price) \(percent.isEmpty ? change : direction.rawValue + percent)"
    }

    /// The time of the quote as seen on `day`: "10:20", "收盤", "12/28 10:20" or "12/28 收盤".
    func timeText(on day: Date) -> String {
        guard let quotedAt else { return "" }
        let time = String(quotedAt.time.prefix(5))
        let text = time >= "13:30" ? "收盤" : time
        guard quotedAt.date != WidgetRefreshPolicy.quoteDate(of: day) else { return text }
        let monthAndDay = quotedAt.date.suffix(4)
        return "\(Int(monthAndDay.prefix(2))!)/\(Int(monthAndDay.suffix(2))!) \(text)"
    }

    /// The time text of the oldest quote, for a widget that shows several stocks.
    static func earliestTimeText(of texts: [WidgetQuoteText], on day: Date) -> String {
        texts.filter { $0.quotedAt != nil }.min { $0.quotedAt! < $1.quotedAt! }?.timeText(on: day) ?? ""
    }

    private static func positive(_ text: String) -> Float? {
        guard let value = Float(text), value.isFinite, value > 0 else { return nil }
        return value
    }

    private static func quotedAt(date: String, time: String) -> QuotedAt? {
        guard date.range(of: #"^\d{8}$"#, options: .regularExpression) != nil,
              time.range(of: #"^\d{2}:\d{2}(:\d{2})?$"#, options: .regularExpression) != nil
        else { return nil }
        return QuotedAt(date: date, time: time)
    }
}
