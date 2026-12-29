## Why

手機鎖定後 App 無法更新股價，現有的即時動態會停在離開 App 時的價格。小工具由系統定時喚醒並自行查價，不需要後端，適合在鎖定畫面偶爾看一眼。

現有的主畫面小工具全天每 15 分鐘要求更新一次，一天 96 次，超過 Apple 文件所說常看的小工具每日約 40–70 次的額度，半夜與週末也在查詢，可能讓盤中的更新變慢。查詢失敗時還會用「請開啟App」取代原本的價格。

## What Changes

- 新增鎖定畫面小工具，顯示使用者選定的一支股票的現價、漲跌與報價時間
- 小工具只在盤中約每 10 分鐘要求更新，收盤後取得最後價格，下一個平日開盤後才恢復；主畫面小工具也適用
- 查詢失敗時沿用上一次的報價，並顯示該報價的時間
- App 查到的報價與追蹤清單會提供給小工具，離開 App 時小工具立即顯示最新價格
- 主畫面小工具的時間改為報價時間，平盤不再顯示為綠色

## Capabilities

### New Capabilities

- `quote-widgets`: 主畫面與鎖定畫面小工具的內容、更新時機、報價沿用與股票選擇

### Modified Capabilities

(none)

## Impact

- Affected specs: `quote-widgets`（新增）
- Affected code:
  - New:
    - `MyTaiwanStock/Shared/Widget/WidgetRefreshPolicy.swift`
    - `MyTaiwanStock/Shared/Widget/WidgetQuoteStore.swift`
    - `MyTaiwanStock/Shared/Widget/WidgetFollowedStocks.swift`
    - `MyTaiwanStock/Shared/Widget/WidgetQuoteLoader.swift`
    - `MyTaiwanStock/Shared/Widget/WidgetQuoteText.swift`
    - `MyTaiwanStock/Util/WidgetDataPublisher.swift`
    - `StockWidget/StockWidgetBundle.swift`
    - `StockWidget/LockScreenQuoteWidget.swift`
    - `StockWidget/SelectStockIntent.swift`
    - `MyTaiwanStockTests/Widget/WidgetRefreshPolicyTests.swift`
    - `MyTaiwanStockTests/Widget/WidgetQuoteStoreTests.swift`
    - `MyTaiwanStockTests/Widget/WidgetQuoteLoaderTests.swift`
    - `MyTaiwanStockTests/Widget/WidgetQuoteTextTests.swift`
    - `MyTaiwanStockTests/Widget/WidgetDataPublisherTests.swift`
    - `MyTaiwanStockTests/Widget/WidgetFollowedStocksTests.swift`
  - Modified:
    - `StockWidget/StockWidget.swift`
    - `MyTaiwanStock/App/SceneDelegate.swift`
    - `MyTaiwanStock/Screens/StockList/ViewModel/StockListViewModel.swift`
    - `MyTaiwanStock/Repository/TWSEStockInfoFetcher.swift`
    - `MyTaiwanStockTests/Screens/StockList/TestStockListViewModel.swift`
    - `MyTaiwanStockTests/Screens/StockList/StockListForegroundRefreshTests.swift`
    - `MyTaiwanStockTests/Screens/StockList/StockPriceWriteBackTests.swift`
    - `MyTaiwanStock.xcodeproj/project.pbxproj`
  - Removed:
    - `StockWidget/WidgetStockData.swift`
