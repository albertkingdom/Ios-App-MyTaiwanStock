//
//  StatisticEmptyStateTests.swift
//  MyTaiwanStockTests
//

import Charts
import CoreData
import XCTest
@testable import MyTaiwanStock

/// The statistics tab shows a placeholder when there is nothing to chart: no records at all, dividends
/// without trades, or everything sold.
@MainActor
final class StatisticEmptyStateTests: XCTestCase {

    private var container: NSPersistentContainer!
    private var viewModel: StatisticViewModel!
    private var window: UIWindow?

    private var context: NSManagedObjectContext { container.viewContext }

    override func setUp() async throws {
        // A store of its own, so the user's records on the simulator are neither read nor changed.
        container = NSPersistentContainer(
            name: "MyTaiwanStock", managedObjectModel: HistoryFixtures.container.managedObjectModel)
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        container.persistentStoreDescriptions = [description]
        container.loadPersistentStores { _, error in XCTAssertNil(error) }
        viewModel = StatisticViewModel(context: context)
    }

    override func tearDown() async throws {
        window?.isHidden = true
        window = nil
        viewModel = nil
        container = nil
    }

    /// `side` is 0 for a buy and 1 for a sell. The stock has no price, so it never counts as an asset.
    @discardableResult
    private func addRecord(side: Int16 = 0, stockNo: String = "EMPTY-STATE-TEST") throws -> NSManagedObject {
        let record = NSEntityDescription.insertNewObject(forEntityName: "InvestHistory", into: context)
        record.setValue(stockNo, forKey: "stockNo")
        record.setValue(side, forKey: "status")
        record.setValue(Int16(1), forKey: "amount")
        record.setValue(Float(10), forKey: "price")
        record.setValue(Date(), forKey: "date")
        try context.save()
        return record
    }

    private func addDividend(_ entity: String = "CashDividend") throws {
        let dividend = NSEntityDescription.insertNewObject(forEntityName: entity, into: context)
        dividend.setValue("EMPTY-STATE-TEST", forKey: "stockNo")
        dividend.setValue(Int16(100), forKey: "amount")
        dividend.setValue(Date(), forKey: "date")
        try context.save()
    }

    private func readState() -> StatisticEmptyState? {
        viewModel.fetchData(to: PieChartView())
        return viewModel.emptyState.value
    }

    // MARK: - View model

    func test_no_state_until_the_records_are_read() {
        XCTAssertNil(viewModel.emptyState.value)
    }

    func test_follows_the_first_record_being_added_and_the_last_one_deleted() throws {
        XCTAssertEqual(readState(), .noRecords)

        let record = try addRecord()
        XCTAssertNil(readState())

        context.delete(record)
        try context.save()
        XCTAssertEqual(readState(), .noRecords)
    }

    func test_dividends_without_trades() throws {
        try addDividend("CashDividend")
        XCTAssertEqual(readState(), .onlyDividends)
    }

    func test_stock_dividends_without_trades() throws {
        try addDividend("StockDividend")
        XCTAssertEqual(readState(), .onlyDividends)
    }

    func test_everything_sold() throws {
        try addRecord(side: 0)
        try addRecord(side: 1)
        XCTAssertEqual(readState(), .noHoldings)
    }

    func test_a_sale_without_a_recorded_buy_is_not_a_holding() throws {
        try addRecord(side: 1)
        XCTAssertEqual(readState(), .noHoldings)
    }

    func test_one_stock_sold_and_another_held() throws {
        try addRecord(side: 0, stockNo: "SOLD")
        try addRecord(side: 1, stockNo: "SOLD")
        try addRecord(side: 0, stockNo: "HELD")
        XCTAssertNil(readState())
    }

    /// The test stock has no saved price, so its asset is 0. It is still held, so it must not read as sold.
    func test_a_holding_without_a_price_is_not_reported_as_sold() throws {
        try addRecord()
        XCTAssertNil(readState())
        XCTAssertTrue(viewModel.stockNoToAssetCombine.value.isEmpty)
    }

    // MARK: - Screen

    private func makeController() throws -> StatisticViewController {
        let tabBar = UIStoryboard(name: "Main", bundle: Bundle(for: StatisticViewController.self))
            .instantiateViewController(withIdentifier: "customTabVC") as! UITabBarController
        let controller = try XCTUnwrap(tabBar.viewControllers?.compactMap { $0 as? StatisticViewController }.first)
        tabBar.viewControllers = nil  // on its own, so an alert is presented from this controller
        controller.viewModel = viewModel
        return controller
    }

    /// Shows the screen in a window and reads the records again: UIKit refuses an alert while the view
    /// is still being added to the window.
    private func show(_ controller: StatisticViewController) {
        let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 400, height: 800))
        window.rootViewController = controller
        window.makeKeyAndVisible()
        self.window = window
        viewModel.fetchData(to: controller.pieChartView)
        window.layoutIfNeeded()
    }

    private func inventoryPlaceholder(_ controller: StatisticViewController) -> UIContentUnavailableConfiguration? {
        let view = controller.tableView1.backgroundView as? UIContentUnavailableView
        return view?.configuration as? UIContentUnavailableConfiguration
    }

    private func assertContent(in controller: StatisticViewController, line: UInt = #line) {
        XCTAssertNil(controller.contentUnavailableConfiguration, line: line)
        XCTAssertNil(controller.tableView1.backgroundView, line: line)
        XCTAssertFalse(controller.pieChartView.isHidden, "pie chart", line: line)
        XCTAssertFalse(controller.segment.isHidden, "segment", line: line)
        XCTAssertFalse(controller.scrollView.isHidden, "lists", line: line)
    }

    private func assertFullPlaceholder(in controller: StatisticViewController, line: UInt = #line) {
        let placeholder = controller.contentUnavailableConfiguration as? UIContentUnavailableConfiguration
        XCTAssertNotNil(placeholder?.image, "placeholder or its illustration is missing", line: line)
        XCTAssertTrue(controller.pieChartView.isHidden, "pie chart", line: line)
        XCTAssertTrue(controller.segment.isHidden, "segment", line: line)
        XCTAssertTrue(controller.scrollView.isHidden, "lists", line: line)
    }

    /// The placeholder covers the inventory page only, so the dividends stay reachable.
    private func assertInventoryPlaceholder(
        _ titleKey: String, in controller: StatisticViewController, line: UInt = #line
    ) {
        XCTAssertNil(controller.contentUnavailableConfiguration, line: line)
        XCTAssertEqual(inventoryPlaceholder(controller)?.text, titleKey.localized, line: line)
        XCTAssertTrue(controller.pieChartView.isHidden, "pie chart", line: line)
        XCTAssertFalse(controller.segment.isHidden, "segment", line: line)
        XCTAssertFalse(controller.scrollView.isHidden, "lists", line: line)
    }

    func test_screen_shows_no_placeholder_before_the_records_are_read() throws {
        let controller = try makeController()
        controller.loadViewIfNeeded()
        assertContent(in: controller)
    }

    func test_screen_swaps_between_placeholder_and_content() throws {
        let controller = try makeController()
        controller.loadViewIfNeeded()

        viewModel.fetchData(to: controller.pieChartView)
        assertFullPlaceholder(in: controller)

        try addRecord(side: 0)
        viewModel.fetchData(to: controller.pieChartView)
        assertContent(in: controller)

        try addRecord(side: 1)
        viewModel.fetchData(to: controller.pieChartView)
        assertInventoryPlaceholder("statisticVC_sold_title", in: controller)

        try addRecord(side: 0)
        viewModel.fetchData(to: controller.pieChartView)
        assertContent(in: controller)
    }

    func test_no_records_shows_the_placeholder_instead_of_the_reminder_alert() throws {
        let controller = try makeController()
        show(controller)
        assertFullPlaceholder(in: controller)
        XCTAssertNil(controller.presentedViewController)
    }

    func test_dividends_without_trades_stay_reachable() throws {
        try addDividend()
        let controller = try makeController()
        show(controller)
        assertInventoryPlaceholder("statisticVC_empty_title", in: controller)
        XCTAssertNil(controller.presentedViewController)
    }

    func test_everything_sold_says_so_and_gives_the_chart_space_to_the_lists() throws {
        try addRecord(side: 0)
        let controller = try makeController()
        controller.loadViewIfNeeded()
        show(controller)
        controller.dismiss(animated: false)
        let chartHeight = controller.pieChartView.frame.height
        let listHeight = controller.scrollView.frame.height

        try addRecord(side: 1)
        viewModel.fetchData(to: controller.pieChartView)
        window?.layoutIfNeeded()

        assertInventoryPlaceholder("statisticVC_sold_title", in: controller)
        XCTAssertGreaterThan(chartHeight, 0)
        XCTAssertEqual(controller.scrollView.frame.height, listHeight + chartHeight, accuracy: 1)
    }

    func test_lists_stay_clear_of_a_trailing_vertical_bar() throws {
        let controller = try makeController()
        controller.additionalSafeAreaInsets = UIEdgeInsets(top: 0, left: 0, bottom: 0, right: 60)
        show(controller)
        let view = controller.view!
        XCTAssertGreaterThanOrEqual(view.safeAreaInsets.right, 60)
        XCTAssertEqual(controller.scrollView.frame.maxX, view.bounds.width - view.safeAreaInsets.right, accuracy: 0.5)
    }

    func test_everything_sold_shows_no_reminder_alert() throws {
        try addRecord(side: 0)
        try addRecord(side: 1)
        let controller = try makeController()
        show(controller)
        XCTAssertNil(controller.presentedViewController)
    }

    /// A holding without a saved price keeps the behavior it had before the placeholders.
    func test_a_holding_without_a_price_keeps_the_content_and_the_reminder_alert() throws {
        try addRecord()
        let controller = try makeController()
        show(controller)
        assertContent(in: controller)
        XCTAssertTrue(controller.presentedViewController is UIAlertController)
    }
}
