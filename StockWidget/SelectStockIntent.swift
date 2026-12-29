//
//  SelectStockIntent.swift
//  StockWidget
//

import AppIntents
import WidgetKit

struct SelectStockIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "選擇股票"
    static let description = IntentDescription("選擇要顯示在鎖定畫面的股票。")

    /// Empty means the first stock of the watchlist shown in the app.
    @Parameter(title: "股票")
    var stock: StockEntity?
}

struct StockEntity: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "股票"
    static let defaultQuery = StockEntityQuery()

    let id: String
    let name: String

    init(_ stock: WidgetStock) {
        id = stock.code
        name = stock.name
    }

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name.isEmpty ? id : "\(id) \(name)")")
    }
}

struct StockEntityQuery: EntityStringQuery {
    /// Answers for every code, see `WidgetFollowedStocks.stock(forCode:)`.
    func entities(for identifiers: [String]) async throws -> [StockEntity] {
        let followed = WidgetFollowedStocks.forAppGroup()
        return identifiers.map { StockEntity(followed.stock(forCode: $0)) }
    }

    func entities(matching string: String) async throws -> [StockEntity] {
        WidgetFollowedStocks.forAppGroup().read()
            .filter { $0.code.localizedCaseInsensitiveContains(string) || $0.name.localizedCaseInsensitiveContains(string) }
            .map(StockEntity.init)
    }

    func suggestedEntities() async throws -> [StockEntity] {
        WidgetFollowedStocks.forAppGroup().read().map(StockEntity.init)
    }
}
