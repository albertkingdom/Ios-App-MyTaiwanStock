## Why

統計分頁用 Core Data `StockNo.currentPrice` 計算市值，但 2025 年 6 月起沒有任何地方更新它，所以新股票的市值是 0、舊股票顯示舊價格。把報價寫回本機可以修好市值，但價格和交易存在同一個資料庫，會帶來兩個副作用：iCloud 自動備份把「只改股價」當成資料變動，以及 Core Data 的歷程紀錄隨每次報價一直增加。

## What Changes

- 股票列表收到有效報價後，把畫面顯示的價格寫回本機；沒有有效價格時保留原值，價格沒變就不存檔。
- iCloud 自動備份改為只看使用者資料（清單、清單內的股票、交易、股利）最後變動的時間，不再看資料庫檔案的修改時間，因此只改股價不會觸發備份。
- 沒有任何使用者資料變動紀錄時不自動備份，全新安裝的空資料庫不會在使用者選擇還原之前蓋掉既有的 iCloud 快照。
- 備份時先在沒有寫入的情況下把資料庫複製到本機暫存，再寫入 iCloud，快照不會混到複製途中的寫入。
- 備份完成時間改記錄「開始複製前」的時間，備份途中發生的變動會留到下次備份。
- App 啟動時清除既有的 Core Data 歷程紀錄，資料庫不會隨報價無限變大。

## Capabilities

### New Capabilities

- `holding-market-value`: 統計分頁的持股市值，以及它使用的本機股價如何更新

### Modified Capabilities

- `icloud-backup`: 自動備份的「資料有變動」改以使用者資料為準，並限制資料庫歷程紀錄的成長

## Impact

- Affected specs: `holding-market-value`（新增）、`icloud-backup`（修改）
- Affected code:
  - New: MyTaiwanStock/Util/UserDataChangeTracker.swift, MyTaiwanStockTests/UserDataChangeTrackerTests.swift, MyTaiwanStockTests/Screens/StockList/StockPriceWriteBackTests.swift
  - Modified: MyTaiwanStock/Screens/StockList/ViewModel/StockListViewModel.swift, MyTaiwanStock/Util/LocalDBService.swift, MyTaiwanStock/Util/ICloudBackupService.swift, MyTaiwanStock/App/AppDelegate.swift, MyTaiwanStockTests/ICloudBackupServiceTests.swift, MyTaiwanStockTests/LocalDBServiceCrashFixesTests.swift, MyTaiwanStock.xcodeproj/project.pbxproj
  - Removed: （無）
