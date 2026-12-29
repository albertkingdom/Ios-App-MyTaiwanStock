//
//  WidgetQuoteLoaderTests.swift
//  MyTaiwanStockTests
//

import Foundation
import Testing
@testable import MyTaiwanStock

struct WidgetQuoteLoaderTests {
    /// Answers the requests in order and repeats the last answer.
    private final class FakeTWSE {
        private(set) var requests: [[String]] = []
        var answers: [Result<[OneDayStockInfoDetail], Error>]
        init(_ answers: Result<[OneDayStockInfoDetail], Error>...) { self.answers = answers }
        func fetch(_ codes: [String]) async throws -> [OneDayStockInfoDetail] {
            requests.append(codes)
            return try (answers.count > 1 ? answers.removeFirst() : answers[0]).get()
        }
    }

    private let container = makeTemporaryContainer()
    private let timeout = URLError(.timedOut)

    private func load(_ codes: [String] = ["2330"], at now: String, from twse: FakeTWSE) async -> WidgetLoad {
        let date = taipei(now)
        return await WidgetQuoteLoader(store: store(at: now), now: { date }, fetch: twse.fetch).load(codes)
    }

    private func store(at now: String) -> WidgetQuoteStore {
        let date = taipei(now)
        return WidgetQuoteStore(containerURL: container, now: { date }, protection: { _ in })
    }

    private func save(_ quote: OneDayStockInfoDetail, at time: String) throws {
        try store(at: time).save(StoredWidgetQuote(quote: quote, fetchedAt: taipei(time)))
    }

    @Test(arguments: [
        // now, received, needs a request
        ("2026-12-29 21:00", "2026-12-29 13:36", false),
        ("2026-12-29 21:00", "2026-12-29 13:20", true),
        ("2026-12-29 13:33", "2026-12-29 13:22", true),
        ("2026-12-29 09:00:30", "2026-12-29 08:59:40", true),
        ("2026-12-27 12:00", "2026-12-25 13:36", false),
        ("2026-12-29 10:25", "2026-12-29 10:24", false),
        ("2026-12-29 10:27", "2026-12-29 10:24", true),
        ("2026-12-29 13:35", "2026-12-29 13:34:30", true),
        ("2026-12-29 08:00", "2026-12-28 13:36", false),
    ])
    func aStoredQuoteIsUsedOnlyWhileItIsCurrent(now: String, received: String, needsRequest: Bool) async throws {
        try save(widgetQuote(current: "2100.0000"), at: received)
        let twse = FakeTWSE(.success([widgetQuote(current: "2120.0000")]))

        let result = await load(at: now, from: twse)

        #expect(twse.requests == (needsRequest ? [["2330"]] : []))
        #expect(result.quotes["2330"]?.quote.current == (needsRequest ? "2120.0000" : "2100.0000"))
        #expect(result.outcome != .failed)
    }

    @Test
    func aFailedRequestIsRepeatedOnceAndThenTheStoredQuoteStays() async throws {
        try save(widgetQuote(current: "2100.0000", time: "10:20:00"), at: "2026-12-29 10:20")
        let twse = FakeTWSE(.failure(timeout))

        let result = await load(at: "2026-12-29 10:30", from: twse)

        #expect(twse.requests.count == 2)
        #expect(result.outcome == .failed)
        #expect(result.quotes["2330"]?.quote.current == "2100.0000")
        #expect(result.quotes["2330"]?.quote.time == "10:20:00")
    }

    @Test
    func theSecondAttemptCanSucceed() async {
        let twse = FakeTWSE(.failure(timeout), .success([widgetQuote()]))
        let result = await load(at: "2026-12-29 10:30", from: twse)
        #expect(twse.requests.count == 2)
        #expect(result.outcome == .current)
        #expect(store(at: "2026-12-29 10:30").quote(for: "2330") != nil)
    }

    @Test
    func aStockMissingFromTheResponseKeepsItsStoredQuote() async throws {
        try save(widgetQuote("6488", current: "520.0000"), at: "2026-12-29 10:20")
        let twse = FakeTWSE(.success([widgetQuote("2330"), widgetQuote("0050")]))

        let result = await load(["0050", "2330", "6488"], at: "2026-12-29 10:30", from: twse)

        #expect(twse.requests == [["0050", "2330", "6488"]])
        #expect(result.quotes["6488"]?.quote.current == "520.0000")
        #expect(result.quotes.count == 3)
        #expect(result.outcome == .failed)
    }

    /// Yesterday's quotes shown after a failure must not look like a market holiday.
    @Test
    func aFailureWithYesterdaysQuoteIsNotAHoliday() async throws {
        try save(widgetQuote(date: "20261228", time: "13:30:00"), at: "2026-12-28 13:36")
        let result = await load(at: "2026-12-29 09:01", from: FakeTWSE(.failure(timeout)))
        #expect(result.quotes["2330"] != nil)
        #expect(result.outcome == .failed)
    }

    @Test
    func anEmptyResponseIsAFailure() async {
        let result = await load(at: "2026-12-29 13:35", from: FakeTWSE(.success([])))
        #expect(result.quotes.isEmpty)
        #expect(result.outcome == .failed)
    }

    @Test
    func quotesFromAnEarlierDayMeanAHoliday() async {
        let twse = FakeTWSE(.success([widgetQuote(date: "20261228")]))
        #expect(await load(at: "2026-12-29 10:00", from: twse).outcome == .outdated)
    }

    @Test
    func storedQuotesAreReadWithoutARequestHoweverOldTheyAre() throws {
        try save(widgetQuote("6488", current: "520.0000", date: "20261228"), at: "2026-12-28 10:20")
        let twse = FakeTWSE(.success([widgetQuote("6488")]))
        let loader = WidgetQuoteLoader(
            store: store(at: "2026-12-29 10:30"), now: { taipei("2026-12-29 10:30") }, fetch: twse.fetch)

        let quotes = loader.stored(["2330", "6488"])

        #expect(twse.requests.isEmpty)
        #expect(quotes["6488"]?.quote.current == "520.0000")
        #expect(quotes["2330"] == nil)
    }

    @Test
    func noStocksNeedNoRequest() async {
        let twse = FakeTWSE(.success([]))
        let result = await load([], at: "2026-12-29 10:00", from: twse)
        #expect(twse.requests.isEmpty)
        #expect(result.outcome == .current)
    }

    @Test
    func aTradePriceIsKeptWhenTheLatestRoundHasNoTradeButAnEstimateIsNot() async throws {
        let noTrade = widgetQuote(current: "-", bids: "2125.0000_", asks: "2130.0000_")
        try save(widgetQuote(current: "2120.0000"), at: "2026-12-29 10:20")
        #expect(await load(at: "2026-12-29 10:30", from: FakeTWSE(.success([noTrade]))).quotes["2330"]?.quote.current == "2120.0000")

        let estimate = widgetQuote("6488", current: "-", bids: "2115.0000_", asks: "2120.0000_").fillingMissingPrice(from: nil)
        try save(estimate, at: "2026-12-29 10:20")
        let later = widgetQuote("6488", current: "-", bids: "2125.0000_", asks: "2130.0000_")
        #expect(await load(["6488"], at: "2026-12-29 10:30", from: FakeTWSE(.success([later]))).quotes["6488"]?.quote.current == "2127.5")
    }
}
