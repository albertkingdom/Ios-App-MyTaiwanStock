## 1. 共用邏輯

新檔案同時加入 App 與 `StockWidgetExtension` target，測試檔加入 `MyTaiwanStockTests`；每項測試都要確認實際執行的數量不是 0。

- [x] 1.1 更新時機由 WidgetRefreshPolicy 決定：依「Refresh widgets during trading hours」由載入結果回傳下次更新時間，並提供最近一次收盤時間與下一個台北時間 00:00。驗證：`WidgetRefreshPolicyTests` 涵蓋規格表格 16 列，在非台北時區的裝置設定下結果相同
- [x] 1.2 報價以每支股票一個檔案存放在 App Group：`WidgetQuoteStore` 讀寫報價、只以較晚的報價覆蓋、刪除超過 7 天的檔案。驗證：`WidgetQuoteStoreTests` 以暫存目錄測試往返內容（含是否為估計價）、較舊的報價不覆蓋、損毀的檔案與未來的取得時間視為沒有報價、7 天的界線；模擬器不支援檔案保護，因此比照 `PendingImportStore` 注入設定保護的函式，測試確認有要求 `completeUntilFirstUserAuthentication`
- [x] 1.3 需要時才查詢，否則使用已存的報價：`WidgetQuoteLoader` 滿足「Query quotes only when stored quotes are not current」與「Keep the last quote when a request fails」，並回傳 `failed`、`outdated` 或 `current`；`TWSEStockInfoFetcher` 可指定逾時。驗證：`WidgetQuoteLoaderTests` 以替身計算請求次數，涵蓋五個查詢情境、兩個失敗情境、空回應、沒有股票、三種載入結果、失敗重試一次、估計價不作為前一筆成交價，以及沒有已存報價
- [x] 1.4 鎖定畫面以符號表示漲跌：`WidgetQuoteText` 由報價產生「Lock Screen quote widget」與「Quote time in widgets」的文字。驗證：`WidgetQuoteTextTests` 涵蓋兩個表格共 11 列、週末情境，以及四捨五入為 `-0.00` 的估計價
- [x] 1.5 每個 timeline 包含跨日的項目：共用函式由同一批報價產生「現在」與「下一個台北時間 00:00」兩個項目。驗證：`WidgetRefreshPolicyTests` 測試週五 13:35 產生的第二個項目日期為週六 00:00，且其時間文字為 `12/25 收盤`

## 2. App 提供資料

- [x] 2.1 App 離開前景時提供資料並要求更新：`WidgetDataPublisher` 在啟動後與 `sceneWillResignActive` 寫入所有清單的股票並要求重新載入。驗證：`WidgetDataPublisherTests` 以替身測試多個清單去除重複與排序、查不到名稱、沒有清單時寫入空陣列、每次執行都要求重新載入一次，且重新載入發生在先前排入的報價寫完之後
- [x] 2.2 App provides quotes and followed stocks to widgets：`StockListViewModel` 每次查詢成功後在背景寫入報價，查詢失敗時不寫入；寫入目的地可注入，`TestStockListViewModel`、`StockListForegroundRefreshTests` 與 `StockPriceWriteBackTests` 改用暫存目錄。驗證：在 `TestStockListViewModel` 加入測試，確認成功時寫入補價後的報價與取得時間，失敗時沒有寫入，且在沒有追蹤清單的模擬器執行這些測試後，App Group 沒有新增報價檔案

## 3. 小工具

- [x] 3.1 Home Screen widget keeps its placement and colors：主畫面小工具改用 `WidgetQuoteLoader`、`WidgetRefreshPolicy` 與報價時間，移除 `WidgetStockData`；timeline 使用 1.5 的函式，時間文字由 `entry.date` 決定；kind 維持 `StockWidget`。驗證：以 timeline Preview 確認跨日後時間文字加上日期，以 Preview 檢視上漲、下跌、平盤、沿用舊報價與沒有股票；在模擬器先安裝 `mvvm` 版本並放置小工具，再安裝新版，確認小工具仍在並顯示報價
- [x] 3.2 Choose the stock of the Lock Screen widget：`SelectStockIntent` 與 `StockEntity` 從 `WidgetFollowedStocks.json` 提供選項，未知代號回傳只有代號的項目。驗證：選股的解析邏輯放在共用的 `WidgetFollowedStocks`，以 `WidgetFollowedStocksTests` 涵蓋規格三個情境與沒有股票
- [x] 3.3 鎖定畫面小工具以 App Intent 選擇股票：新增 `LockScreenQuoteWidget` 的長方形與單行樣式，`StockWidgetBundle` 成為 `@main`；查價與更新時間使用 `WidgetQuoteLoader` 與 `WidgetRefreshPolicy`，timeline 使用 1.5 的函式，時間文字由 `entry.date` 決定。驗證：以 timeline Preview 確認跨日後時間文字加上日期，以 Preview 檢視兩種樣式的上漲、下跌、沒有報價、沒有股票，以及最長的文字（`▼205.00 10.000% 12/28 10:20`）；數字與時間不得被截斷，放不下時縮小字級；延伸功能建置成功且沒有新的警告
- [x] 3.4 Placed widgets never show sample prices：非預覽的快照改用已存的報價，不送出請求。驗證：`WidgetQuoteLoaderTests` 確認讀取已存報價時沒有請求，且不論多舊都會回傳

## 4. 整合驗證

- [x] 4.1 執行完整測試與 `ci.yml` 中的 `StockWidgetExtension` 建置。驗證：以 `-parallel-testing-enabled NO` 執行，失敗數為 0
- [ ] 4.2 在模擬器或實機放置鎖定畫面小工具並選擇其他清單的股票，在 App 切到該清單後鎖定手機，於收盤後進行。驗證：截圖確認顯示選定的股票，且價格與清單相同
- [ ] 4.3 【使用者操作】在實機以 TestFlight 版本放置兩個小工具，於一個交易日的盤中約每 30 分鐘記錄一次報價時間，並在收盤後、晚上與隔天開盤前各看一次。驗證：盤中報價時間持續前進，收盤後顯示「收盤」，晚上維持不變，隔天開盤前顯示前一日的日期與「收盤」；記錄實際間隔，供決定是否調整 10 分鐘。不可用 Xcode 執行的版本量測，偵錯時不受更新額度限制
