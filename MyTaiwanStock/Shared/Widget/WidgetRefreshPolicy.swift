//
//  WidgetRefreshPolicy.swift
//  MyTaiwanStock
//
//  Compiled into the app (for tests) and the widget extension, so it only depends on Foundation.
//

import Foundation

enum WidgetLoadOutcome: Equatable {
    /// At least one stock that needed a request received no new quote.
    case failed
    /// Nothing failed, but every quote is dated an earlier day: probably a market holiday.
    case outdated
    case current
}

/// Decides when widgets ask for their next refresh and which stored quotes are still good enough.
///
/// The system grants a widget roughly 40 to 70 refreshes a day, so they are spent on trading hours.
/// All times are Asia/Taipei, whatever the time zone of the device.
enum WidgetRefreshPolicy {
    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Taipei")!
        return calendar
    }()

    private static let sessionInterval: TimeInterval = 10 * 60
    private static let holidayInterval: TimeInterval = 60 * 60
    private static let retryAfterClose: TimeInterval = 30 * 60
    private static let sharedQuoteAge: TimeInterval = 2 * 60

    static func nextRefresh(after now: Date, outcome: WidgetLoadOutcome) -> Date {
        guard isWeekday(now) else { return nextWeekdayOpening(after: now) }
        let close = time(13, 30, on: now)
        // Closing prices of single stocks can be delayed until 13:33.
        let settled = time(13, 35, on: now)

        if now < time(9, 0, on: now) { return time(9, 1, on: now) }
        if now < close {
            if outcome == .outdated { return min(now + holidayInterval, settled) }
            let next = now + sessionInterval
            return next < close ? next : settled
        }
        if now < settled { return settled }
        if outcome == .failed, now < time(18, 0, on: now) { return now + retryAfterClose }
        return nextWeekdayOpening(after: now)
    }

    /// Whether a quote received at `receivedAt` can be shown at `now` without a request.
    static func isStillCurrent(receivedAt: Date, now: Date) -> Bool {
        let opening = time(9, 0, on: now)
        if isWeekday(now), now >= opening, now < time(13, 35, on: now) {
            return receivedAt >= opening && now.timeIntervalSince(receivedAt) <= sharedQuoteAge
        }
        return receivedAt >= mostRecentClose(before: now)
    }

    /// The latest weekday 13:35 that is not after `now`.
    static func mostRecentClose(before now: Date) -> Date {
        var day = now
        while true {
            let settled = time(13, 35, on: day)
            if isWeekday(day), settled <= now { return settled }
            day = calendar.date(byAdding: .day, value: -1, to: day)!
        }
    }

    /// The dates of the entries built from one load. The second one only changes the time text, which
    /// names the day once the quote is no longer from today.
    static func entryDates(from now: Date) -> [Date] {
        [now, calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))!]
    }

    /// The day in the format of the quotes, e.g. "20261229".
    static func quoteDate(of date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d%02d%02d", parts.year!, parts.month!, parts.day!)
    }

    private static func nextWeekdayOpening(after now: Date) -> Date {
        var day = now
        repeat {
            day = calendar.date(byAdding: .day, value: 1, to: day)!
        } while !isWeekday(day)
        return time(9, 1, on: day)
    }

    private static func isWeekday(_ date: Date) -> Bool {
        !calendar.isDateInWeekend(date)
    }

    private static func time(_ hour: Int, _ minute: Int, on date: Date) -> Date {
        calendar.date(bySettingHour: hour, minute: minute, second: 0, of: date)!
    }
}
