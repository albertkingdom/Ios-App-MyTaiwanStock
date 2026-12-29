//
//  StockListForegroundRefreshTests.swift
//  MyTaiwanStockTests
//

import XCTest
@testable import MyTaiwanStock

/// Entering the background stops the quote timer, and `viewWillAppear` does not run when the app
/// comes back, so the list has to start fetching again on its own.
@MainActor
final class StockListForegroundRefreshTests: XCTestCase {
    private var repository: MockNetworkService!
    private var viewModel: StockListViewModel!
    private var controller: StockListViewController!
    private var navigation: UINavigationController!
    private var window: UIWindow!
    private var savedFirstTimeFlag: Any?

    override func setUp() async throws {
        try await super.setUp()
        // Keeps the first-launch walkthrough off the screen.
        savedFirstTimeFlag = UserDefaults.standard.object(forKey: UserDefaults.isFirstTimeOpenApp)
        UserDefaults.standard.set(false, forKey: UserDefaults.isFirstTimeOpenApp)

        repository = MockNetworkService()
        repository.mockStockList = [
            MyTaiwanStock.ListStruct(name: "自選", stockNos: [MyTaiwanStock.StockNoStruct(currentPrice: 0, stockNo: "2330")])
        ]
        viewModel = StockListViewModel(repository: repository, coordinator: MockStockListCoordinator())
        viewModel.userDefault = UserDefaults(suiteName: "test-\(UUID().uuidString)")
        viewModel.widgetQuotes = DiscardingWidgetQuotes()

        controller = UIStoryboard(name: "Main", bundle: Bundle(for: StockListViewController.self))
            .instantiateViewController(withIdentifier: "stockListVC") as? StockListViewController
        controller.configure(with: viewModel)
        navigation = UINavigationController(rootViewController: controller)
        window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844))
        window.rootViewController = navigation
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
    }

    override func tearDown() async throws {
        viewModel.cancelTimer()
        window.isHidden = true
        window.rootViewController = nil
        window = nil
        navigation = nil
        controller = nil
        viewModel = nil
        repository = nil
        UserDefaults.standard.set(savedFirstTimeFlag, forKey: UserDefaults.isFirstTimeOpenApp)
        try await super.tearDown()
    }

    private func leaveAndReturnToTheApp() {
        NotificationCenter.default.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
        repository.fetchOneDayStockInfoCalled = false
        repository.lastFetchedStockList = []
        NotificationCenter.default.post(name: UIApplication.willEnterForegroundNotification, object: nil)
    }

    func test_returning_to_the_app_fetches_the_quotes_of_the_shown_list() {
        XCTAssertEqual(repository.lastFetchedStockList, ["2330"], "the list is loaded when it appears")

        leaveAndReturnToTheApp()

        XCTAssertEqual(repository.lastFetchedStockList, ["2330"])
    }

    /// The list fetches when it appears again, so it must not poll behind another screen.
    func test_returning_to_the_app_does_not_fetch_while_the_list_is_off_screen() {
        window.rootViewController = UIViewController()
        window.layoutIfNeeded()
        XCTAssertNil(controller.viewIfLoaded?.window)

        leaveAndReturnToTheApp()

        XCTAssertFalse(repository.fetchOneDayStockInfoCalled)
    }
}
