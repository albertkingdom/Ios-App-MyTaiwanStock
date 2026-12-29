//
//  WidgetQuoteStoreTests.swift
//  MyTaiwanStockTests
//

import Foundation
import Testing
@testable import MyTaiwanStock

struct WidgetQuoteStoreTests {
    private let container = makeTemporaryContainer()
    private let now = taipei("2026-12-29 10:24:30")

    private func makeStore(now: Date? = nil, protection: @escaping (URL) throws -> Void = { _ in }) -> WidgetQuoteStore {
        let date = now ?? self.now
        return WidgetQuoteStore(containerURL: container, now: { date }, protection: protection)
    }

    @Test
    func aQuoteIsReadBackUnchanged() throws {
        let estimated = widgetQuote(current: "-", bids: "2115.0000_", asks: "2120.0000_").fillingMissingPrice(from: nil)
        try makeStore().save(StoredWidgetQuote(quote: estimated, fetchedAt: now))

        let stored = try #require(makeStore().quote(for: "2330"))
        #expect(stored.quote.current == "2117.5")
        #expect(stored.isPriceEstimated)
        #expect(stored.fetchedAt == now)
        #expect(stored.quote.shortName == "台積電")
        #expect(stored.quote.date == "20261229")
        #expect(makeStore().quote(for: "6488") == nil)
    }

    @Test
    func onlyALaterQuoteReplacesTheStoredOne() throws {
        let store = makeStore()
        try store.save(StoredWidgetQuote(quote: widgetQuote(current: "2120"), fetchedAt: now))

        try store.save(StoredWidgetQuote(quote: widgetQuote(current: "2100"), fetchedAt: now - 20))
        #expect(store.quote(for: "2330")?.quote.current == "2120")

        try store.save(StoredWidgetQuote(quote: widgetQuote(current: "2130"), fetchedAt: now + 20))
        #expect(store.quote(for: "2330")?.quote.current == "2130")
    }

    @Test
    func aDamagedFileCountsAsNoQuoteAndCanBeReplaced() throws {
        let store = makeStore()
        try store.save(StoredWidgetQuote(quote: widgetQuote(), fetchedAt: now))
        try Data("{".utf8).write(to: container.appendingPathComponent("WidgetQuotes/2330.json"))
        #expect(store.quote(for: "2330") == nil)

        try store.save(StoredWidgetQuote(quote: widgetQuote(), fetchedAt: now))
        #expect(store.quote(for: "2330") != nil)
    }

    @Test
    func aQuoteFromTheFutureIsIgnoredAndCanBeReplaced() throws {
        try makeStore().save(StoredWidgetQuote(quote: widgetQuote(current: "1"), fetchedAt: now + 3600))
        #expect(makeStore().quote(for: "2330") == nil)

        try makeStore().save(StoredWidgetQuote(quote: widgetQuote(current: "2120"), fetchedAt: now))
        #expect(makeStore().quote(for: "2330")?.quote.current == "2120")
    }

    @Test
    func quotesOlderThanSevenDaysAreDeleted() throws {
        let week: TimeInterval = 7 * 24 * 60 * 60
        let store = makeStore()
        try store.save(StoredWidgetQuote(quote: widgetQuote("2330"), fetchedAt: now - week))
        try store.save(StoredWidgetQuote(quote: widgetQuote("6488"), fetchedAt: now - week - 1))

        store.deleteExpired()

        let files = try FileManager.default.contentsOfDirectory(atPath: container.appendingPathComponent("WidgetQuotes").path)
        #expect(files == ["2330.json"])
    }

    /// The simulator does not implement file protection, so this checks that it is asked for.
    @Test
    func everyWrittenFileIsProtected() throws {
        var protected: [String] = []
        let store = makeStore(protection: { protected.append($0.lastPathComponent) })
        try store.save(StoredWidgetQuote(quote: widgetQuote(), fetchedAt: now))
        #expect(protected == ["2330.json"])
    }

    @Test
    func withoutAContainerNothingIsStored() throws {
        let store = WidgetQuoteStore(containerURL: nil)
        try store.save(StoredWidgetQuote(quote: widgetQuote(), fetchedAt: now))
        store.deleteExpired()
        #expect(store.quote(for: "2330") == nil)
    }

    @Test
    func aCodeCannotLeaveTheFolder() throws {
        try makeStore().save(StoredWidgetQuote(quote: widgetQuote("../2330"), fetchedAt: now))
        #expect(try FileManager.default.contentsOfDirectory(atPath: container.path).isEmpty)
    }
}
