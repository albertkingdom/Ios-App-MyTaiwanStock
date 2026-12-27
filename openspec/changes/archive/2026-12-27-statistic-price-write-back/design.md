## Context

- `StatisticViewModel` 每次進入統計分頁時，用 `ChartService.calculateStockNoToAsset2()` 把持股乘上 `StockNo.currentPrice`，市值 0 的項目會被濾掉。
- `StockListViewModel` 只抓目前清單的報價，畫面顯示中每 60 秒一次。
- `DefaultICloudBackupService` 用主資料庫檔案的修改時間判斷資料有沒有變動。SQLite 使用 WAL，寫入先進 `-wal` 檔，主檔要等 checkpoint 才更新，所以修改時間既不代表使用者資料有變動，也不會及時反映變動。
- App 啟動時 `SceneDelegate` 先觸發自動備份，再詢問是否還原。全新安裝時從未備份過，會直接把空資料庫寫進 iCloud，蓋掉使用者正要還原的快照。
- 備份依序複製主檔、`-wal`、`-shm`，沒有擋住同時發生的 Core Data 寫入。
- 所有裝置共用同一份 iCloud 快照，後寫入的會取代先前的。
- 資料庫開啟了 `NSPersistentHistoryTrackingKey`。App 沒有任何地方讀取歷程。曾經開啟過歷程的資料庫若改為不開啟，Core Data 會以唯讀方式開啟，因此不能直接關閉。

## Goals / Non-Goals

**Goals:**

- 統計分頁的市值等於持股乘上股票列表最近顯示的價格。
- 只改股價不會觸發 iCloud 自動備份；使用者改了清單、交易或股利則會。
- 沒有使用者資料的裝置不會自動覆寫既有快照。
- 快照是同一時間點的完整資料庫。
- 歷程紀錄不會跨越 App 啟動持續累積。

**Non-Goals:**

- 不改 `StatisticViewController` 與 `StatisticViewModel`（另一個分支正在修改）。
- 不為沒有顯示的清單另外抓報價。
- 不改快照格式、每小時一次的限制、還原流程，也不處理多台裝置同時編輯的合併。
- 不改 Core Data model，不把股價移到別的儲存位置。

## Decisions

### 報價寫回既有的 currentPrice 欄位

由 `StockListViewModel` 在收到報價後呼叫既有的 `updateStockNoInDBwithPrice`，寫入的就是列表顯示的價格，同一檔股票在所有清單的資料一起更新。替代方案是把股價存到另一個檔案，可以避開備份與歷程的副作用，但需要改統計分頁的讀取方式，與正在進行的分支衝突。

### 用使用者資料變動時間判斷是否備份

新增 `UserDataChangeTracker`，監聽 `viewContext` 的 will-save 與 did-save 通知。will-save 時檢查即將存檔的物件：有新增、刪除，或更新的欄位不只 `StockNo.currentPrice`，就算使用者資料變動；did-save 時才把時間寫進 `UserDefaults`，存檔失敗不會記錄。每次 will-save 都重新判斷，不沿用上次結果，避免存檔失敗後的下一次純報價存檔被誤算。通知在存檔的執行緒同步處理。監聽 context 而不是在每個寫入函式加呼叫，是因為有些刪除與改名直接呼叫 `context.save()`，日後新增的寫入也不會漏掉。

替代方案：比較資料庫檔案內容（每次都要讀整個資料庫）、讀取 Core Data 歷程（會和清除歷程互相牽制），都不採用。

tracker 由 `LocalDBService` 持有（`userDataChangeTracker`，使用 `UserDefaults.standard`），`DefaultICloudBackupService.shared` 從 `LocalDBService.shared.userDataChangeTracker.lastChangeDate` 讀取。初始值與監聽都只在 `LocalDBService` 的 `init` 設定一次，不放在 `loadPersistentStores()`，因為還原後也會執行它；還原沿用同一個 `viewContext`，不需要重新監聽。

### 沒有變動時間就不自動備份

`lastUserDataChange()` 為 nil 代表這台裝置沒有記錄過使用者資料變動，自動備份直接略過，不論是否備份過。手動備份不受影響。只要有變動時間而從未備份過，仍然會執行第一次備份。

### 升級時以檔案時間設定初始值

第一次執行新版時，在載入資料庫之前先讀取主檔與 `-wal` 檔較新的修改時間，載入後確認資料庫有清單、股票、交易或股利，才用它作為初始值，之後不再使用檔案時間。這樣升級前尚未備份的交易會被備份，而升級前沒有變動的裝置不會因為升級就覆蓋快照。沒有資料庫檔案（全新安裝）或資料庫是空的時不設定變動時間。

這個判斷一生只做一次，用另一個旗標記錄「已判斷過」，全新安裝也要寫入旗標。否則第二次啟動時資料庫檔案已存在，空資料庫又會被當成有變動。

### 複製資料庫時擋住寫入

備份分兩步：先在 `viewContext.performAndWait` 內把主檔、`-wal`、`-shm` 複製到本機暫存資料夾，再從暫存寫入 iCloud，最後刪除暫存。App 只透過 `viewContext` 寫入，所以複製期間不會有寫入或 checkpoint。較慢的 iCloud 寫入不佔用主執行緒。替代方案是偵測到寫入就重做，但報價每分鐘寫入一次，流程較複雜。

### 備份時間記錄在開始複製之前

備份在 actor 上執行，使用者可能同時存檔。備份前先取時間，成功後寫入該時間，途中的變動時間會比它晚，下次檢查就會備份。手動備份相同。

### 啟動時清除全部歷程

沒有程式讀取歷程，所以啟動時以 `NSPersistentHistoryChangeRequest.deleteHistory(before:)` 清除目前時間以前的全部歷程，不保留天數。失敗時只記錄 log，下次啟動再清。清除不經過 `context.save()`，不會被當成使用者資料變動。

## Implementation Contract

**Behavior**

- 列表收到報價後，統計分頁下次顯示時的市值為持股乘上該價格。顯示價格無法解析成大於 0 的數字時，本機價格不變。
- 所有價格都沒變時，不發生 Core Data 存檔。
- 只改股價後，不論經過多久，自動備份都不寫入快照。改了使用者資料且距上次備份滿 1 小時，才寫入。
- 手動備份仍然立即執行。有使用者資料但從未備份過時，自動備份會執行；沒有使用者資料變動時間時不執行。
- 啟動後，先前的歷程紀錄已清除，清單、股票、交易與股利不變。

**Interface / data shape**

- `UserDataChangeTracker(userDefaults:clock:)`
  - `lastChangeDate: Date?`：存在 `UserDefaults` 的 `UserDataChangeTracker.lastChangeDate`
  - `static latestModificationDate(ofStoreAt:)`：主檔與 `-wal` 較新的修改時間，沒有檔案時為 nil
  - `seedIfNeeded(storeDate:hasUserData:)`：沒有值、有檔案時間且有使用者資料時，寫入該檔案時間
  - 「已判斷過」旗標存在 `UserDataChangeTracker.didSeed`；`seedIfNeeded` 無論有沒有檔案都會寫入，之後呼叫不做任何事
  - `startObserving(_ context:)`：開始監聽；重複呼叫只保留最後一個 context
- `DefaultICloudBackupService` 的初始化參數新增 `lastUserDataChange: () -> Date?`，取代以檔案修改時間判斷；另新增 `withStoreWritesPaused: (() throws -> Void) throws -> Void`，正式版以 `viewContext.performAndWait` 實作
- `BackupDestination.write(snapshotAt:)` 收到的是暫存複本的路徑
- `LocalDBService.purgePersistentHistory()`：由 `AppDelegate` 啟動時呼叫

**Failure modes**

- 存檔失敗：不更新變動時間，錯誤處理維持各呼叫處原本的方式。
- 複製到暫存或寫入 iCloud 失敗：刪除暫存，不更新上次備份時間，下次檢查會重試。
- 清除歷程失敗：記錄 log，App 繼續執行。

**Acceptance criteria**

- `StockPriceWriteBackTests`、`UserDataChangeTrackerTests`、`ICloudBackupServiceTests`、`LocalDBServiceCrashFixesTests` 與其餘既有測試全部通過。
- 模擬器中，列表價格乘上持股等於統計分頁市值。

**Scope boundaries**

- 範圍內：報價寫回、自動備份的變動判斷、歷程清除，以及對應測試。
- 範圍外：Non-Goals 列出的項目。

## Risks / Trade-offs

- [快照裡的股價可能不是最新] → 還原後列表抓到報價就會更新，不影響交易資料。
- [使用者把系統時間往回調，變動時間可能早於上次備份] → 與原本用檔案時間時相同，手動備份不受影響。
- [App 長時間不重新啟動，歷程會累積到下次啟動] → 估計 20 檔股票整個交易日約 190 KB，可以接受。
- [全新安裝後從快照還原，變動時間仍是 nil，要等使用者下次修改才會自動備份] → 此時內容與快照相同，不會遺失資料。
- [升級時的檔案時間可能因 checkpoint 或資料庫升級而較新，造成多一次備份] → 只會發生一次，與原本的行為相同。
