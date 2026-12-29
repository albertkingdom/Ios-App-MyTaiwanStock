//
//  WidgetDataPublisher.swift
//  MyTaiwanStock
//

import UIKit
import WidgetKit

protocol WidgetQuoteSaving {
    func save(_ quotes: [OneDayStockInfoDetail], fetchedAt: Date)
}

/// Hands quotes and followed stocks to the widgets.
///
/// `publish` runs at launch and when the app leaves the active state, so no other place has to tell the
/// widgets about added, removed, renamed, imported or restored lists. Reloads requested while the app is
/// in the foreground do not use up the refreshes the system grants a widget.
final class WidgetDataPublisher: WidgetQuoteSaving {
    static let shared = WidgetDataPublisher()

    private let store: WidgetQuoteStore
    private let followedStocks: WidgetFollowedStocks
    private let reloadWidgets: () -> Void
    private let beginBackgroundTask: @MainActor () -> (@Sendable () -> Void)
    /// Serial, so a reload always comes after the quotes that were handed over before it.
    private let queue = DispatchQueue(label: "com.a2006mike.MyTaiwanStock.widget-data", qos: .userInitiated)

    init(
        store: WidgetQuoteStore = .forAppGroup(),
        followedStocks: WidgetFollowedStocks = .forAppGroup(),
        reloadWidgets: @escaping () -> Void = { WidgetCenter.shared.reloadAllTimelines() },
        beginBackgroundTask: @escaping @MainActor () -> (@Sendable () -> Void) = WidgetDataPublisher.beginSystemBackgroundTask
    ) {
        self.store = store
        self.followedStocks = followedStocks
        self.reloadWidgets = reloadWidgets
        self.beginBackgroundTask = beginBackgroundTask
    }

    func save(_ quotes: [OneDayStockInfoDetail], fetchedAt: Date) {
        queue.async { [store] in
            for quote in quotes {
                do {
                    try store.save(StoredWidgetQuote(quote: quote, fetchedAt: fetchedAt))
                } catch {
                    logger.error("widget quote could not be stored: \(error.localizedDescription)")
                }
            }
        }
    }

    /// Lists come from the view context and names from a main actor repository, so both are read here
    /// before the files are written in the background.
    @MainActor
    func publish(lists: [ListStruct], entries: [StockListEntry]) {
        let stocks = Self.stocks(in: lists, entries: entries)
        let endBackgroundTask = beginBackgroundTask()
        queue.async { [store, followedStocks, reloadWidgets] in
            do {
                try followedStocks.write(stocks)
            } catch {
                logger.error("followed stocks could not be stored: \(error.localizedDescription)")
            }
            store.deleteExpired()
            reloadWidgets()
            endBackgroundTask()
        }
    }

    static func stocks(in lists: [ListStruct], entries: [StockListEntry]) -> [WidgetStock] {
        let codes = Set(lists.flatMap { $0.stockNos.compactMap(\.stockNo) }.filter { !$0.isEmpty })
        let names = Dictionary(
            entries.lazy.filter { codes.contains($0.code) }.map { ($0.code, $0.name) },
            uniquingKeysWith: { first, _ in first })
        return codes.sorted().map { WidgetStock(code: $0, name: names[$0] ?? "") }
    }

    /// Returns the closure that ends the task. The system may also end it first when time runs out.
    @MainActor
    private static func beginSystemBackgroundTask() -> (@Sendable () -> Void) {
        let application = UIApplication.shared
        var identifier = UIBackgroundTaskIdentifier.invalid
        let end: @MainActor () -> Void = {
            guard identifier != .invalid else { return }
            application.endBackgroundTask(identifier)
            identifier = .invalid
        }
        identifier = application.beginBackgroundTask(withName: "WidgetData") {
            MainActor.assumeIsolated { end() }
        }
        return { DispatchQueue.main.async { MainActor.assumeIsolated { end() } } }
    }
}
