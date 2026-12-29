//
//  WidgetFollowedStocks.swift
//  MyTaiwanStock
//
//  Compiled into the app and the widget extension, so it only depends on Foundation.
//

import Foundation

struct WidgetStock: Codable, Hashable {
    let code: String
    let name: String
}

/// The stocks of all watchlists, written by the app and offered by the Lock Screen widget as choices.
struct WidgetFollowedStocks {
    private let fileURL: URL?

    init(containerURL: URL?) {
        fileURL = containerURL?.appendingPathComponent("WidgetFollowedStocks.json")
    }

    static func forAppGroup() -> WidgetFollowedStocks {
        WidgetFollowedStocks(containerURL: FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: WidgetQuoteStore.appGroupIdentifier))
    }

    func read() -> [WidgetStock] {
        guard let fileURL, let data = try? Data(contentsOf: fileURL) else { return [] }
        return (try? JSONDecoder().decode([WidgetStock].self, from: data)) ?? []
    }

    func write(_ stocks: [WidgetStock]) throws {
        guard let fileURL else { return }
        try JSONEncoder().encode(stocks).write(to: fileURL, options: .atomic)
    }

    /// Always answers, also for a stock that is no longer followed: without an answer the system would
    /// drop the stock the user chose for the widget.
    func stock(forCode code: String) -> WidgetStock {
        read().first { $0.code == code } ?? WidgetStock(code: code, name: "")
    }

    /// The stock a Lock Screen widget shows: the chosen one, or the first of the current watchlist.
    func stockToShow(chosenCode: String?, currentList: [String]) -> WidgetStock? {
        (chosenCode ?? currentList.sorted().first).map(stock(forCode:))
    }

    /// The codes of the watchlist shown in the app, ordered by stock number.
    static func currentList(
        userDefaults: UserDefaults? = UserDefaults(suiteName: WidgetQuoteStore.appGroupIdentifier)
    ) -> [String] {
        (userDefaults?.stringArray(forKey: "stockNos") ?? []).filter { !$0.isEmpty }.sorted()
    }
}
