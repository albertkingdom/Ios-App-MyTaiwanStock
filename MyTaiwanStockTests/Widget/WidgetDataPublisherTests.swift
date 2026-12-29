//
//  WidgetDataPublisherTests.swift
//  MyTaiwanStockTests
//

import XCTest
@testable import MyTaiwanStock

@MainActor
final class WidgetDataPublisherTests: XCTestCase {
    private let container = makeTemporaryContainer()
    private let entries = [
        StockListEntry(code: "2330", name: "台積電", market: .tse),
        StockListEntry(code: "6488", name: "環球晶", market: .otc),
        StockListEntry(code: "1101", name: "台泥", market: .tse),
    ]
    private var store: WidgetQuoteStore { WidgetQuoteStore(containerURL: container, protection: { _ in }) }
    private var followed: WidgetFollowedStocks { WidgetFollowedStocks(containerURL: container) }

    private func list(_ codes: String?...) -> MyTaiwanStock.ListStruct {
        MyTaiwanStock.ListStruct(name: "自選", stockNos: codes.map { MyTaiwanStock.StockNoStruct(currentPrice: 0, stockNo: $0) })
    }

    func test_the_stocks_of_all_lists_are_written_once_and_sorted() {
        let stocks = WidgetDataPublisher.stocks(in: [list("6488", "2330"), list("2330", "9999", "", nil)], entries: entries)
        XCTAssertEqual(stocks, [
            WidgetStock(code: "2330", name: "台積電"), WidgetStock(code: "6488", name: "環球晶"), WidgetStock(code: "9999", name: ""),
        ])
    }

    func test_publishing_reloads_once_after_everything_was_stored() {
        let reloaded = expectation(description: "widgets reloaded")
        let taskEnded = expectation(description: "background task ended")
        var seen: (quote: String?, stocks: [WidgetStock])?
        let publisher = WidgetDataPublisher(
            store: store, followedStocks: followed,
            reloadWidgets: { [store, followed] in
                seen = (store.quote(for: "2330")?.quote.current, followed.read())
                reloaded.fulfill()
            },
            beginBackgroundTask: { { taskEnded.fulfill() } })

        publisher.save([widgetQuote(current: "2120.0000")], fetchedAt: Date())
        publisher.publish(lists: [list("2330")], entries: entries)

        wait(for: [reloaded, taskEnded], timeout: 5, enforceOrder: true)
        XCTAssertEqual(seen?.quote, "2120.0000")
        XCTAssertEqual(seen?.stocks, [WidgetStock(code: "2330", name: "台積電")])
    }

    func test_without_lists_the_earlier_choices_are_removed() throws {
        try followed.write([WidgetStock(code: "2330", name: "台積電")])
        let ended = expectation(description: "done")
        WidgetDataPublisher(
            store: store, followedStocks: followed, reloadWidgets: {}, beginBackgroundTask: { { ended.fulfill() } }
        ).publish(lists: [], entries: entries)
        wait(for: [ended], timeout: 5)
        XCTAssertTrue(followed.read().isEmpty)
        XCTAssertTrue(FileManager.default.fileExists(atPath: container.appendingPathComponent("WidgetFollowedStocks.json").path))
    }
}
