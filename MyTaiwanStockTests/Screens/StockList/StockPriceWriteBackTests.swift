//
//  StockPriceWriteBackTests.swift
//  MyTaiwanStockTests
//

import Combine
import CoreData
import XCTest
@testable import MyTaiwanStock

/// The statistics tab values holdings with `StockNo.currentPrice`, so the quotes the stock list
/// receives have to be written back to Core Data.
///
/// Swaps `LocalDBService.shared.container`; see `DuplicateStockNoTests` for why that needs XCTest.
@MainActor
final class StockPriceWriteBackTests: XCTestCase {
    private var originalContainer: NSPersistentContainer!
    private var context: NSManagedObjectContext!
    private var repository: LocalPriceRepository!
    private var viewModel: StockListViewModel!

    override func setUp() async throws {
        try await super.setUp()
        originalContainer = LocalDBService.shared.container
        let container = NSPersistentContainer(
            name: "MyTaiwanStock",
            managedObjectModel: originalContainer.managedObjectModel
        )
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        description.shouldAddStoreAsynchronously = false
        container.persistentStoreDescriptions = [description]
        container.loadPersistentStores { _, error in XCTAssertNil(error) }
        LocalDBService.shared.container = container
        context = container.viewContext

        repository = LocalPriceRepository()
        viewModel = StockListViewModel(repository: repository, coordinator: MockStockListCoordinator())
        viewModel.userDefault = UserDefaults(suiteName: "test-\(UUID().uuidString)")
        viewModel.widgetQuotes = DiscardingWidgetQuotes()
    }

    override func tearDown() async throws {
        viewModel.cancelTimer()
        viewModel = nil
        repository = nil
        context = nil
        LocalDBService.shared.container = originalContainer
        try await super.tearDown()
    }

    func test_a_received_quote_becomes_the_market_value_in_statistics() throws {
        insertStock("2330", price: 0)
        insertStock("0050", price: 80)
        insertHistory("2330", amount: 1000, status: 0)
        insertHistory("2330", amount: 400, status: 1)
        insertHistory("0050", amount: 100, status: 0)

        receiveQuotes([quote("2330", current: "2100.0000"), quote("0050", current: "95.5000")])

        let assets = try statisticAssets()
        XCTAssertEqual(assets["2330"], 600 * 2100)
        XCTAssertEqual(assets["0050"], 100 * 95.5)
    }

    func test_a_quote_updates_the_stock_in_every_list() {
        insertStock("2330", price: 0, list: "A")
        insertStock("2330", price: 500, list: "B")

        receiveQuotes([quote("2330", current: "2100.0000")])

        XCTAssertEqual(prices(of: "2330"), [2100, 2100])
    }

    func test_a_quote_without_a_price_keeps_the_stored_price() {
        insertStock("2330", price: 2100)
        insertStock("0050", price: 80)
        insertStock("2317", price: 200)

        // No trade and no previous close, a price of zero, and no quote at all.
        receiveQuotes(
            [quote("2330", current: "-", yesterDayPrice: "-"), quote("0050", current: "0.0000")],
            for: ["2330", "0050", "2317"]
        )

        XCTAssertEqual(prices(of: "2330"), [2100])
        XCTAssertEqual(prices(of: "0050"), [80])
        XCTAssertEqual(prices(of: "2317"), [200])
    }

    func test_only_a_changed_price_is_saved() {
        insertStock("2330", price: 0)
        var saves = 0
        let observer = NotificationCenter.default.addObserver(
            forName: .NSManagedObjectContextDidSave, object: context, queue: nil
        ) { _ in saves += 1 }
        defer { NotificationCenter.default.removeObserver(observer) }

        receiveQuotes([quote("2330", current: "2100.0000")])
        XCTAssertEqual(saves, 1)

        receiveQuotes([quote("2330", current: "2100.0000")])
        XCTAssertEqual(saves, 1, "the same price must not be saved again")

        receiveQuotes([quote("2330", current: "2105.0000")])
        XCTAssertEqual(saves, 2)
    }

    // MARK: - Helpers

    private func receiveQuotes(_ quotes: [OneDayStockInfoDetail], for stockNos: [String]? = nil) {
        repository.mockOneDayStockInfo = OneDayStockInfo(msgArray: quotes)
        let received = expectation(description: "quotes received")
        let cancellable = viewModel.stockCellDatasCombine.dropFirst().first().sink { _ in received.fulfill() }
        viewModel.repeatFetch(stockNos: stockNos ?? quotes.map(\.stockNo))
        wait(for: [received], timeout: 5)
        cancellable.cancel()
        viewModel.cancelTimer()
    }

    private func quote(
        _ stockNo: String, current: String, yesterDayPrice: String = "0"
    ) -> OneDayStockInfoDetail {
        let json = ["c": stockNo, "z": current, "y": yesterDayPrice, "o": "-", "d": "20261224"]
        return try! JSONDecoder().decode(OneDayStockInfoDetail.self, from: JSONEncoder().encode(json))
    }

    /// Market values by stock number, computed the way the statistics tab does.
    private func statisticAssets() throws -> [String: Double] {
        let histories = try context.fetch(NSFetchRequest<MyTaiwanStock.InvestHistory>(entityName: "InvestHistory"))
        let stocks = LocalDBService.shared.fetchStockPriceFromDB(with: histories.compactMap(\.stockNo))
        let statistics = try XCTUnwrap(
            ChartService(historyList: histories, stockNoObjects: stocks).calculateStockNoToAsset2()
        )
        return Dictionary(uniqueKeysWithValues: statistics.map { ($0.stockNo, $0.totalAssets) })
    }

    private func insertStock(_ stockNo: String, price: Double, list name: String = "自選") {
        let list = NSEntityDescription.insertNewObject(forEntityName: "List", into: context)
        list.setValue(name, forKey: "name")
        let stock = NSEntityDescription.insertNewObject(forEntityName: "StockNo", into: context)
        stock.setValue(stockNo, forKey: "stockNo")
        stock.setValue(price, forKey: "currentPrice")
        stock.setValue(list, forKey: "ofList")
        try! context.save()
    }

    private func insertHistory(_ stockNo: String, amount: Int16, status: Int16) {
        let history = NSEntityDescription.insertNewObject(forEntityName: "InvestHistory", into: context)
        history.setValue(stockNo, forKey: "stockNo")
        history.setValue(amount, forKey: "amount")
        history.setValue(status, forKey: "status")
        history.setValue(Float(100), forKey: "price")
        history.setValue(Date(), forKey: "date")
        try! context.save()
    }

    private func prices(of stockNo: String) -> [Double] {
        let request = NSFetchRequest<NSManagedObject>(entityName: "StockNo")
        request.predicate = NSPredicate(format: "stockNo == %@", stockNo)
        return try! context.fetch(request).compactMap { $0.value(forKey: "currentPrice") as? Double }
    }
}

/// Mock quotes, real local storage for the prices.
private final class LocalPriceRepository: MockNetworkService {
    override func updateStockNoInDBwithPrice(stockNos: [String], cellViewModels: [StockCellViewModel]) {
        LocalDBService.shared.updateStockNoInDBwithPrice(stockNos: stockNos, cellViewModels: cellViewModels)
    }
}
