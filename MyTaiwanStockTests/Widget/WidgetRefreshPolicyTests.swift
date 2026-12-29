//
//  WidgetRefreshPolicyTests.swift
//  MyTaiwanStockTests
//

import Foundation
import Testing
@testable import MyTaiwanStock

// 2026-12-29 is a Tuesday.
struct WidgetRefreshPolicyTests {
    @Test(arguments: [
        ("2026-12-29 08:59", WidgetLoadOutcome.current, "2026-12-29 09:01"),
        ("2026-12-29 09:01", .current, "2026-12-29 09:11"),
        ("2026-12-29 10:00", .failed, "2026-12-29 10:10"),
        ("2026-12-29 09:01", .failed, "2026-12-29 09:11"),
        ("2026-12-29 13:19", .current, "2026-12-29 13:29"),
        ("2026-12-29 13:20", .current, "2026-12-29 13:35"),
        ("2026-12-29 13:32", .current, "2026-12-29 13:35"),
        ("2026-12-29 13:35", .current, "2026-12-30 09:01"),
        ("2026-12-29 13:35", .failed, "2026-12-29 14:05"),
        ("2026-12-29 18:00", .failed, "2026-12-30 09:01"),
        ("2026-12-25 13:35", .current, "2026-12-28 09:01"),
        ("2026-12-26 10:00", .current, "2026-12-28 09:01"),
        ("2026-12-26 10:00", .failed, "2026-12-28 09:01"),
        ("2026-12-29 10:00", .outdated, "2026-12-29 11:00"),
        ("2026-12-29 13:00", .outdated, "2026-12-29 13:35"),
    ])
    func nextRefresh(now: String, outcome: WidgetLoadOutcome, expected: String) {
        #expect(WidgetRefreshPolicy.nextRefresh(after: taipei(now), outcome: outcome) == taipei(expected))
    }

    /// The device can be set to another time zone, where the Taipei session falls on another day.
    @Test
    func theTimeZoneOfTheDeviceDoesNotMatter() {
        #expect(WidgetRefreshPolicy.calendar.timeZone.identifier == "Asia/Taipei")
        // Monday 17:01 in Los Angeles is Tuesday 09:01 in Taipei.
        let now = ISO8601DateFormatter().date(from: "2026-12-28T17:01:00-08:00")!
        #expect(WidgetRefreshPolicy.nextRefresh(after: now, outcome: .current) == taipei("2026-12-29 09:11"))
    }

    @Test(arguments: [
        ("2026-12-29 13:35", "2026-12-29 13:35"),
        ("2026-12-29 13:34", "2026-12-28 13:35"),
        ("2026-12-27 21:00", "2026-12-25 13:35"),
        ("2026-12-28 08:00", "2026-12-25 13:35"),
    ])
    func mostRecentClose(now: String, expected: String) {
        #expect(WidgetRefreshPolicy.mostRecentClose(before: taipei(now)) == taipei(expected))
    }

    @Test
    func aTimelineLoadedOnFridayNamesTheDayOnSaturday() {
        let dates = WidgetRefreshPolicy.entryDates(from: taipei("2026-12-25 13:35"))
        #expect(dates == [taipei("2026-12-25 13:35"), taipei("2026-12-26 00:00")])

        let quote = StoredWidgetQuote(quote: widgetQuote(date: "20261225", time: "13:30:00"), fetchedAt: dates[0])
        let text = WidgetQuoteText(code: "2330", name: "", stored: quote)
        #expect(dates.map(text.timeText(on:)) == ["收盤", "12/25 收盤"])
    }
}
