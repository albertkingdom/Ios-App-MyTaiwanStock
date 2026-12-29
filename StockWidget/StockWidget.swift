//
//  StockWidget.swift
//  StockWidget
//
//  Created by Albert Lin on 2022/4/2.
//

import WidgetKit
import SwiftUI
import os

let logger = Logger(subsystem: "com.a2006mike.MyTaiwanStock", category: "YourCategory")

/// One moment of a widget. The texts depend on `date`, because a quote names its day once it is no
/// longer from today.
struct QuoteEntry: TimelineEntry {
    let date: Date
    let stocks: [WidgetQuoteText]
}

enum QuoteTimeline {
    /// Loads the stocks and plans the next refresh.
    static func make(for stocks: [WidgetStock], loader: WidgetQuoteLoader = WidgetQuoteLoader()) async -> Timeline<QuoteEntry> {
        let load = await loader.load(stocks.map(\.code))
        if load.outcome == .failed {
            logger.error("Widget fetch failed; showing stored quotes")
        }
        let texts = stocks.map { WidgetQuoteText(code: $0.code, name: $0.name, stored: load.quotes[$0.code]) }
        let now = Date()
        return Timeline(
            entries: WidgetRefreshPolicy.entryDates(from: now).map { QuoteEntry(date: $0, stocks: texts) },
            policy: .after(WidgetRefreshPolicy.nextRefresh(after: now, outcome: load.outcome)))
    }

    /// The entry for a moment when the system cannot wait for a request. It uses real quotes, because sample
    /// prices in a widget the user has placed would look real.
    static func snapshot(of stocks: [WidgetStock], loader: WidgetQuoteLoader = WidgetQuoteLoader()) -> QuoteEntry {
        let quotes = loader.stored(stocks.map(\.code))
        return QuoteEntry(
            date: Date(),
            stocks: stocks.map { WidgetQuoteText(code: $0.code, name: $0.name, stored: quotes[$0.code]) })
    }

    /// Shown while the system has no real entry, and in the widget gallery.
    static let sample = [
        sampleText("2330", "台積電", "2120.0000", "2065.0000"),
        sampleText("0050", "元大台灣50", "89.2500", "87.0500"),
    ]

    static func sampleText(
        _ code: String, _ name: String, _ price: String, _ reference: String,
        date: String = "20261224", time: String = "13:30:00"
    ) -> WidgetQuoteText {
        let json = ["c": code, "n": name, "z": price, "y": reference, "o": price, "d": date, "t": time]
        let quote = (try? JSONEncoder().encode(json))
            .flatMap { try? JSONDecoder().decode(OneDayStockInfoDetail.self, from: $0) }
        return WidgetQuoteText(
            code: code, name: name, stored: quote.map { StoredWidgetQuote(quote: $0, fetchedAt: Date()) })
    }

    /// 2026-12-24 10:00 in Taipei, the day of the sample quotes.
    static let sampleDate = Date(timeIntervalSince1970: 1_798_077_600)
}

struct Provider: TimelineProvider {
    private static let maximumStocks = 3

    func placeholder(in context: Context) -> QuoteEntry {
        QuoteEntry(date: QuoteTimeline.sampleDate, stocks: QuoteTimeline.sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (QuoteEntry) -> ()) {
        completion(context.isPreview ? placeholder(in: context) : QuoteTimeline.snapshot(of: Self.stocks()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<QuoteEntry>) -> ()) {
        Task { completion(await QuoteTimeline.make(for: Self.stocks())) }
    }

    private static func stocks() -> [WidgetStock] {
        let followed = WidgetFollowedStocks.forAppGroup()
        return WidgetFollowedStocks.currentList().prefix(maximumStocks).map(followed.stock(forCode:))
    }
}

struct StockWidgetEntryView: View {
    let entry: QuoteEntry

    var body: some View {
        Group {
            if entry.stocks.isEmpty {
                Text("請在 App 加入股票")
                    .foregroundColor(.secondary)
            } else {
                quotes
            }
        }
        .frame(maxHeight: .infinity)
        .padding(.horizontal, 10)
        .widgetBackground(Color(.systemBackground))
    }

    private var quotes: some View {
        VStack(spacing: 0) {
            ForEach(entry.stocks, id: \.code) { stock in
                HStack(alignment: .center) {
                    VStack {
                        Text(stock.code)
                            .font(.body)
                            .foregroundColor(.primary)
                            .fontWeight(.bold)
                            .frame(maxWidth: .infinity)

                        Text(stock.name)
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    Spacer()
                    Text(stock.price)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity, alignment: .trailing)

                    Text(stock.direction == .down ? "-\(stock.change)" : stock.change)
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .foregroundColor(color(of: stock.direction))
                }
                .padding(.trailing)
                .frame(maxWidth: .infinity)

                Divider()
            }

            Spacer()
            HStack {
                Image(systemName: "clock")
                Text(WidgetQuoteText.earliestTimeText(of: entry.stocks, on: entry.date))
            }
            .padding(5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundColor(.secondary)
            .font(.system(size: 12))
        }
    }

    private func color(of direction: WidgetQuoteText.Direction) -> Color {
        switch direction {
        case .up: return .red
        case .down: return .green
        case .flat: return .primary
        }
    }
}

struct StockWidget: Widget {
    let kind: String = "StockWidget"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: Provider()) { entry in
            StockWidgetEntryView(entry: entry)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .configurationDisplayName("即時股價")
        .description("檢閱追蹤清單的即時股價。")
        .supportedFamilies([.systemMedium])
    }
}

#Preview("跨日與漲跌", as: .systemMedium) {
    StockWidget()
} timeline: {
    let stocks = [
        QuoteTimeline.sampleText("0050", "元大台灣50", "87.0500", "87.0500"),
        QuoteTimeline.sampleText("1213", "大飲", "6.3500", "6.8800"),
        QuoteTimeline.sampleText("2330", "台積電", "2120.0000", "2065.0000"),
    ]
    QuoteEntry(date: QuoteTimeline.sampleDate, stocks: stocks)
    QuoteEntry(date: WidgetRefreshPolicy.entryDates(from: QuoteTimeline.sampleDate)[1], stocks: stocks)
    QuoteEntry(date: QuoteTimeline.sampleDate, stocks: [WidgetQuoteText(code: "2330", name: "台積電", stored: nil)])
    QuoteEntry(date: QuoteTimeline.sampleDate, stocks: [])
}
