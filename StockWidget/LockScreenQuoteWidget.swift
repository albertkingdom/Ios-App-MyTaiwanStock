//
//  LockScreenQuoteWidget.swift
//  StockWidget
//

import SwiftUI
import WidgetKit

struct LockScreenQuoteProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> QuoteEntry {
        QuoteEntry(date: QuoteTimeline.sampleDate, stocks: Array(QuoteTimeline.sample.prefix(1)))
    }

    func snapshot(for configuration: SelectStockIntent, in context: Context) async -> QuoteEntry {
        context.isPreview ? placeholder(in: context) : QuoteTimeline.snapshot(of: stocks(for: configuration))
    }

    func timeline(for configuration: SelectStockIntent, in context: Context) async -> Timeline<QuoteEntry> {
        await QuoteTimeline.make(for: stocks(for: configuration))
    }

    private func stocks(for configuration: SelectStockIntent) -> [WidgetStock] {
        let stock = WidgetFollowedStocks.forAppGroup().stockToShow(
            chosenCode: configuration.stock?.id, currentList: WidgetFollowedStocks.currentList())
        return stock.map { [$0] } ?? []
    }
}

struct LockScreenQuoteView: View {
    @Environment(\.widgetFamily) private var family
    let entry: QuoteEntry

    var body: some View {
        content
            .containerBackground(.clear, for: .widget)
    }

    @ViewBuilder
    private var content: some View {
        if let stock = entry.stocks.first {
            if family == .accessoryInline {
                Text(stock.inline)
            } else {
                rectangular(stock)
            }
        } else {
            Text("請在 App 加入股票")
        }
    }

    private func rectangular(_ stock: WidgetQuoteText) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(stock.title)
                .font(.caption)
            Text(stock.price)
                .font(.headline)
                .widgetAccentable()
            // Cutting off digits would show a wrong number, so long texts get smaller instead.
            Text(stock.detail(on: entry.date))
                .font(.caption)
                .minimumScaleFactor(0.5)
        }
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct LockScreenQuoteWidget: Widget {
    let kind = "LockScreenQuoteWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: kind, intent: SelectStockIntent.self, provider: LockScreenQuoteProvider()) { entry in
            LockScreenQuoteView(entry: entry)
        }
        .configurationDisplayName("單一股票")
        .description("在鎖定畫面查看一支股票的價格。")
        .supportedFamilies([.accessoryRectangular, .accessoryInline])
    }
}

#Preview("長方形", as: .accessoryRectangular) {
    LockScreenQuoteWidget()
} timeline: {
    let rise = [QuoteTimeline.sampleText("2330", "台積電", "2120.0000", "2065.0000")]
    QuoteEntry(date: QuoteTimeline.sampleDate, stocks: rise)
    QuoteEntry(date: WidgetRefreshPolicy.entryDates(from: QuoteTimeline.sampleDate)[1], stocks: rise)
    QuoteEntry(date: WidgetRefreshPolicy.entryDates(from: QuoteTimeline.sampleDate)[1],
               stocks: [QuoteTimeline.sampleText("2330", "台積電", "1845.0000", "2050.0000", time: "10:20:00")])
    QuoteEntry(date: QuoteTimeline.sampleDate, stocks: [WidgetQuoteText(code: "2330", name: "台積電", stored: nil)])
    QuoteEntry(date: QuoteTimeline.sampleDate, stocks: [])
}

#Preview("單行", as: .accessoryInline) {
    LockScreenQuoteWidget()
} timeline: {
    QuoteEntry(date: QuoteTimeline.sampleDate, stocks: [QuoteTimeline.sampleText("2330", "台積電", "2120.0000", "2065.0000")])
    QuoteEntry(date: QuoteTimeline.sampleDate, stocks: [QuoteTimeline.sampleText("1213", "大飲", "6.3500", "6.8800")])
}
