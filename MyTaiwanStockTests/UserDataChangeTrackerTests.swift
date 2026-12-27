//
//  UserDataChangeTrackerTests.swift
//  MyTaiwanStockTests
//

import CoreData
import XCTest
@testable import MyTaiwanStock

final class UserDataChangeTrackerTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1_800_000_000)
    private var clock: FakeBackupClock!
    private var userDefaults: UserDefaults!
    private var suiteName: String!
    private var tracker: UserDataChangeTracker!
    private var container: NSPersistentContainer!
    private var context: NSManagedObjectContext { container.viewContext }

    override func setUp() {
        super.setUp()
        suiteName = "UserDataChangeTrackerTests-\(UUID().uuidString)"
        userDefaults = UserDefaults(suiteName: suiteName)
        clock = FakeBackupClock(fixedNow: start)
        container = NSPersistentContainer(
            name: "MyTaiwanStock",
            managedObjectModel: LocalDBService.shared.container.managedObjectModel
        )
        let description = NSPersistentStoreDescription()
        description.type = NSInMemoryStoreType
        description.shouldAddStoreAsynchronously = false
        container.persistentStoreDescriptions = [description]
        container.loadPersistentStores { _, error in XCTAssertNil(error) }
        tracker = UserDataChangeTracker(userDefaults: userDefaults, clock: clock)
    }

    override func tearDown() {
        tracker = nil
        container = nil
        userDefaults.removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    // MARK: - Saves that count

    func test_adding_a_trade_counts() {
        assertRecorded { insertTrade() }
    }

    func test_deleting_a_trade_counts() throws {
        let trade = insertTrade()
        try context.save()

        assertRecorded { context.delete(trade) }
    }

    func test_adding_a_dividend_counts() {
        assertRecorded {
            let dividend = insert("CashDividend")
            dividend.setValue("2330", forKey: "stockNo")
            dividend.setValue(Date(), forKey: "date")
        }
    }

    func test_adding_a_stock_to_a_list_counts() throws {
        let list = insertList("自選")
        try context.save()

        assertRecorded { insertStock("2330", into: list) }
    }

    func test_price_and_trade_in_one_save_count() throws {
        let stock = insertStock("2330", into: insertList("自選"))
        try context.save()

        assertRecorded {
            stock.setValue(2120.0, forKey: "currentPrice")
            insertTrade()
        }
    }

    /// These paths save the context themselves instead of going through `LocalDBService.saveContext()`.
    func test_renaming_a_list_removing_a_stock_and_deleting_a_list_count() throws {
        insertStock("2330", into: insertList("自選"))
        try context.save()

        assertRecorded(saves: false) {
            MyTaiwanStock.List.updateName(
                with: MyTaiwanStock.ListStruct(name: "新名稱", stockNos: []), in: context, currentName: "自選")
        }
        assertRecorded(saves: false) {
            MyTaiwanStock.StockNo.delete(
                with: MyTaiwanStock.StockNoStruct(currentPrice: 0, stockNo: "2330"), listName: "新名稱", in: context)
        }
        assertRecorded(saves: false) {
            MyTaiwanStock.List.delete(with: MyTaiwanStock.ListStruct(name: "新名稱", stockNos: []), in: context)
        }
    }

    // MARK: - Saves that do not count

    func test_a_price_update_does_not_count() throws {
        let stock = insertStock("2330", into: insertList("自選"))
        try context.save()
        tracker.startObserving(context)

        stock.setValue(2120.0, forKey: "currentPrice")
        try context.save()

        XCTAssertNil(tracker.lastChangeDate)
    }

    func test_a_failed_save_does_not_count_and_does_not_affect_the_next_one() throws {
        let stock = insertStock("2330", into: insertList("自選"))
        try context.save()
        tracker.startObserving(context)

        let invalid = insert("List")
        invalid.setValue(nil, forKey: "name")
        XCTAssertThrowsError(try context.save())
        XCTAssertNil(tracker.lastChangeDate)

        context.delete(invalid)
        stock.setValue(2120.0, forKey: "currentPrice")
        try context.save()

        XCTAssertNil(tracker.lastChangeDate)
    }

    // MARK: - First run

    func test_first_run_after_an_update_uses_the_store_date() {
        tracker.seedIfNeeded(storeDate: start, hasUserData: true)

        XCTAssertEqual(tracker.lastChangeDate, start)
    }

    func test_first_run_with_an_empty_store_records_nothing() {
        tracker.seedIfNeeded(storeDate: start, hasUserData: false)

        XCTAssertNil(tracker.lastChangeDate)
    }

    func test_a_fresh_install_stays_unrecorded_on_the_second_launch() {
        tracker.seedIfNeeded(storeDate: nil, hasUserData: false)
        tracker.seedIfNeeded(storeDate: start, hasUserData: true)

        XCTAssertNil(tracker.lastChangeDate)
    }

    func test_a_recorded_date_is_not_replaced_by_the_store_date() {
        userDefaults.set(start, forKey: UserDataChangeTracker.lastChangeDateKey)

        tracker.seedIfNeeded(storeDate: start.addingTimeInterval(500), hasUserData: true)

        XCTAssertEqual(tracker.lastChangeDate, start)
    }

    func test_store_date_is_the_later_of_the_store_and_its_wal_file() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).sqlite")
        let wal = SQLiteStoreFileSet(mainURL: url).walURL
        defer { [url, wal].forEach { try? FileManager.default.removeItem(at: $0) } }
        XCTAssertNil(UserDataChangeTracker.latestModificationDate(ofStoreAt: url))

        try write(to: url, modifiedAt: start)
        XCTAssertEqual(UserDataChangeTracker.latestModificationDate(ofStoreAt: url), start)

        try write(to: wal, modifiedAt: start.addingTimeInterval(60))
        XCTAssertEqual(
            UserDataChangeTracker.latestModificationDate(ofStoreAt: url), start.addingTimeInterval(60))
    }

    // MARK: - Helpers

    /// Runs `change` a minute later than the previous one and expects that time to be recorded.
    private func assertRecorded(
        saves: Bool = true, file: StaticString = #filePath, line: UInt = #line, _ change: () -> Void
    ) {
        tracker.startObserving(context)
        clock.fixedNow = clock.fixedNow.addingTimeInterval(60)
        change()
        if saves {
            XCTAssertNoThrow(try context.save(), file: file, line: line)
        }
        XCTAssertEqual(tracker.lastChangeDate, clock.fixedNow, file: file, line: line)
    }

    private func write(to url: URL, modifiedAt date: Date) throws {
        try Data("x".utf8).write(to: url)
        try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: url.path)
    }

    private func insert(_ entity: String) -> NSManagedObject {
        NSEntityDescription.insertNewObject(forEntityName: entity, into: context)
    }

    @discardableResult
    private func insertTrade() -> NSManagedObject {
        let trade = insert("InvestHistory")
        trade.setValue("2330", forKey: "stockNo")
        trade.setValue(Date(), forKey: "date")
        return trade
    }

    private func insertList(_ name: String) -> NSManagedObject {
        let list = insert("List")
        list.setValue(name, forKey: "name")
        return list
    }

    @discardableResult
    private func insertStock(_ stockNo: String, into list: NSManagedObject) -> NSManagedObject {
        let stock = insert("StockNo")
        stock.setValue(stockNo, forKey: "stockNo")
        stock.setValue(list, forKey: "ofList")
        return stock
    }
}
