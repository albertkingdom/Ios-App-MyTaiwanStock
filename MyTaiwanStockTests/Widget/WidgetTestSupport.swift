//
//  WidgetTestSupport.swift
//  MyTaiwanStockTests
//

import Foundation
@testable import MyTaiwanStock

/// Dates are written in Asia/Taipei, e.g. "2026-12-29 09:01".
func taipei(_ text: String) -> Date {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = TimeZone(identifier: "Asia/Taipei")
    formatter.dateFormat = text.count > 16 ? "yyyy-MM-dd HH:mm:ss" : "yyyy-MM-dd HH:mm"
    return formatter.date(from: text)!
}

func widgetQuote(
    _ code: String = "2330", name: String = "台積電", current: String = "2120.0000",
    yesterday: String = "2065.0000", open: String = "2100.0000", date: String = "20261229",
    time: String = "10:20:05", bids: String = "-", asks: String = "-"
) -> OneDayStockInfoDetail {
    let json = [
        "c": code, "n": name, "nf": name, "z": current, "y": yesterday, "o": open,
        "h": open, "l": open, "d": date, "t": time, "b": bids, "a": asks,
    ]
    return try! JSONDecoder().decode(OneDayStockInfoDetail.self, from: JSONEncoder().encode(json))
}

/// A folder that stands in for the App Group container.
func makeTemporaryContainer() -> URL {
    let url = FileManager.default.temporaryDirectory.appendingPathComponent("widget-\(UUID().uuidString)")
    try! FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    return url
}

struct DiscardingWidgetQuotes: WidgetQuoteSaving {
    func save(_ quotes: [OneDayStockInfoDetail], fetchedAt: Date) {}
}
