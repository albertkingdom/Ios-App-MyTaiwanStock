//
//  WidgetQuoteLoader.swift
//  MyTaiwanStock
//
//  Compiled into the app (for tests) and the widget extension, so it only depends on Foundation.
//

import Foundation

struct WidgetLoad {
    var quotes: [String: StoredWidgetQuote]
    var outcome: WidgetLoadOutcome
}

/// Loads the quotes of a widget. The system can ask for a new timeline at any time, so stored quotes are
/// used whenever they are still current, and also when TWSE does not answer.
struct WidgetQuoteLoader {
    static let requestTimeout: TimeInterval = 8
    private static let maximumAttempts = 2

    let store: WidgetQuoteStore
    let fetch: ([String]) async throws -> [OneDayStockInfoDetail]
    let now: () -> Date

    init(
        store: WidgetQuoteStore = .forAppGroup(),
        now: @escaping () -> Date = Date.init,
        fetch: @escaping ([String]) async throws -> [OneDayStockInfoDetail] = Self.fetchFromTWSE
    ) {
        self.store = store
        self.now = now
        self.fetch = fetch
    }

    /// The stored quotes, however old, without a request.
    func stored(_ codes: [String]) -> [String: StoredWidgetQuote] {
        var quotes: [String: StoredWidgetQuote] = [:]
        for code in codes { quotes[code] = store.quote(for: code) }
        return quotes
    }

    func load(_ codes: [String]) async -> WidgetLoad {
        var quotes = stored(codes)

        let startedAt = now()
        var missing = Set(codes.filter { code in
            guard let stored = quotes[code] else { return true }
            return !WidgetRefreshPolicy.isStillCurrent(receivedAt: stored.fetchedAt, now: startedAt)
        })

        if !missing.isEmpty {
            // Keeps the order of `codes` and asks for each stock once.
            var requested = Set<String>()
            let needed = codes.filter { missing.contains($0) && requested.insert($0).inserted }
            for quote in await fetchWithRetry(needed) where missing.remove(quote.stockNo) != nil {
                let previous = quotes[quote.stockNo].flatMap { $0.isPriceEstimated ? nil : $0.quote }
                let stored = StoredWidgetQuote(quote: quote.fillingMissingPrice(from: previous), fetchedAt: now())
                quotes[quote.stockNo] = stored
                try? store.save(stored)
            }
        }
        return WidgetLoad(quotes: quotes, outcome: outcome(of: quotes, missing: missing))
    }

    private func outcome(of quotes: [String: StoredWidgetQuote], missing: Set<String>) -> WidgetLoadOutcome {
        guard missing.isEmpty else { return .failed }
        let today = WidgetRefreshPolicy.quoteDate(of: now())
        let isOutdated = !quotes.isEmpty && quotes.values.allSatisfy { !$0.quote.date.isEmpty && $0.quote.date < today }
        return isOutdated ? .outdated : .current
    }

    private func fetchWithRetry(_ codes: [String]) async -> [OneDayStockInfoDetail] {
        for _ in 0..<Self.maximumAttempts {
            if let quotes = try? await fetch(codes) { return quotes }
        }
        return []
    }

    static func fetchFromTWSE(_ codes: [String]) async throws -> [OneDayStockInfoDetail] {
        try await withCheckedThrowingContinuation { continuation in
            TWSEStockInfoFetcher().fetchOneDayStockInfo(stockList: codes, timeout: requestTimeout) { result in
                continuation.resume(with: result.map(\.msgArray))
            }
        }
    }
}
