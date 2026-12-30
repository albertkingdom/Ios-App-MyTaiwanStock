//
//  WidgetFollowedStocksTests.swift
//  MyTaiwanStockTests
//

import Foundation
import Testing
@testable import MyTaiwanStock

struct WidgetFollowedStocksTests {
    private let followed = WidgetFollowedStocks(containerURL: makeTemporaryContainer())
    private let stocks = [WidgetStock(code: "2330", name: "台積電"), WidgetStock(code: "6488", name: "環球晶")]

    @Test
    func theStocksOfEveryListAreOffered() throws {
        try followed.write(stocks)
        #expect(followed.read() == stocks)
        #expect(followed.stockToShow(chosenCode: "6488", currentList: ["2330"]) == stocks[1])
    }

    @Test
    func withoutAChoiceTheFirstStockOfTheCurrentListIsShown() throws {
        try followed.write(stocks)
        #expect(followed.stockToShow(chosenCode: nil, currentList: ["2330", "0050"])?.code == "0050")
        #expect(followed.stockToShow(chosenCode: nil, currentList: ["2330"]) == stocks[0])
    }

    @Test
    func aChosenStockStaysAfterItIsNoLongerFollowed() throws {
        try followed.write([stocks[0]])
        #expect(followed.stockToShow(chosenCode: "6488", currentList: ["2330"]) == WidgetStock(code: "6488", name: ""))
    }

    @Test
    func withoutAnyStockThereIsNothingToShow() {
        #expect(followed.read().isEmpty)
        #expect(followed.stockToShow(chosenCode: nil, currentList: []) == nil)
    }

    @Test
    func theCurrentListIsSortedAndHasNoBlankCodes() {
        let defaults = UserDefaults(suiteName: "test-\(UUID().uuidString)")!
        #expect(WidgetFollowedStocks.currentList(userDefaults: defaults).isEmpty)
        defaults.set(["2330", "", "0050"], forKey: "stockNos")
        #expect(WidgetFollowedStocks.currentList(userDefaults: defaults) == ["0050", "2330"])
    }
}
