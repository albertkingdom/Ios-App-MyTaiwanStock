//
//  WidgetQuoteTextTests.swift
//  MyTaiwanStockTests
//

import Foundation
import Testing
@testable import MyTaiwanStock

struct WidgetQuoteTextTests {
    private let today = taipei("2026-12-29 14:00")

    private func text(_ quote: OneDayStockInfoDetail) -> WidgetQuoteText {
        WidgetQuoteText(code: quote.stockNo, name: "", stored: StoredWidgetQuote(quote: quote, fetchedAt: today))
    }

    @Test(arguments: [
        (widgetQuote(time: "13:30:00"), "2330 台積電", "2120.00", "▲55.00 2.663% 收盤", "2330 2120.00 ▲2.663%"),
        (widgetQuote("1213", name: "大飲", current: "6.3500", yesterday: "6.8800"), "1213 大飲", "6.35", "▼0.53 7.703% 10:20", "1213 6.35 ▼7.703%"),
        (widgetQuote(current: "2065.0000"), "2330 台積電", "2065.00", "0.00 0.000% 10:20", "2330 2065.00 0.000%"),
        (widgetQuote(current: "-", open: "-", time: "09:00:10"), "2330 台積電", "2065.00", "- 09:00", "2330 2065.00 -"),
        (widgetQuote(yesterday: "0"), "2330 台積電", "2120.00", "- 10:20", "2330 2120.00 -"),
        (widgetQuote(current: "0", yesterday: "-"), "2330 台積電", "-", "- 10:20", "2330 - -"),
    ])
    func quoteText(quote: OneDayStockInfoDetail, title: String, price: String, detail: String, inline: String) {
        let text = text(quote)
        #expect(text.title == title)
        #expect(text.price == price)
        #expect(text.detail(on: today) == detail)
        #expect(text.inline == inline)
    }

    @Test(arguments: [
        ("20261229", "10:20:05", "10:20"),
        ("20261229", "13:30:00", "收盤"),
        ("20261228", "10:20:05", "12/28 10:20"),
        ("20261228", "13:30:00", "12/28 收盤"),
        ("", "13:30:00", ""),
        ("20261229", "", ""),
        ("20261229", "-", ""),
    ])
    func timeText(date: String, time: String, expected: String) {
        #expect(text(widgetQuote(date: date, time: time)).timeText(on: today) == expected)
    }

    /// Estimated prices can differ from the reference by less than a displayed digit.
    @Test
    func aChangeShownAsZeroHasNoMark() {
        let text = text(widgetQuote(current: "2064.9999"))
        #expect(text.direction == .flat)
        #expect(text.changeWithMark == "0.00")
    }

    @Test
    func withoutAQuoteOnlyTheStockIsNamed() {
        let text = WidgetQuoteText(code: "2330", name: "台積電", stored: nil)
        #expect(text.title == "2330 台積電")
        #expect(text.price == "-")
        #expect(text.detail(on: today) == "-")
        #expect(WidgetQuoteText(code: "2330", name: "", stored: nil).title == "2330")
    }

    @Test
    func severalStocksShowTheOldestTime() {
        let texts = [
            text(widgetQuote("0050", time: "10:30:00")),
            text(widgetQuote("2330", date: "20261228", time: "13:30:00")),
            WidgetQuoteText(code: "6488", name: "", stored: nil),
        ]
        #expect(WidgetQuoteText.earliestTimeText(of: texts, on: today) == "12/28 收盤")
        #expect(WidgetQuoteText.earliestTimeText(of: [texts[2]], on: today) == "")
    }
}
