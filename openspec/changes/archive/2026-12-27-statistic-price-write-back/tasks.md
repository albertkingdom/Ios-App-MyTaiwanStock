## 1. 統計市值

- [x] 1.1 實作「報價寫回既有的 currentPrice 欄位」，滿足 "Market value uses the latest price shown in the stock list"、"Stored price is kept when there is no valid price" 與 "Unchanged prices are not saved"：先在 `StockPriceWriteBackTests` 寫測試並確認修正前失敗，再讓 `StockListViewModel` 收到報價後呼叫 `updateStockNoInDBwithPrice`。驗證：`StockPriceWriteBackTests` 四個測試通過

## 2. 自動備份的變動判斷

- [x] 2.1 建立 `UserDataChangeTracker` 的介面（尚不記錄）與 `UserDataChangeTrackerTests`，新檔案加入 `project.pbxproj`。測試使用獨立的 `UserDefaults` 與暫存 container，涵蓋：規格表格中的每一種存檔（刪除清單、改名、移除股票走 `List.delete`、`List.updateName`、`StockNo.delete`）、存檔失敗後接著純報價存檔不記錄、初始值（沒有檔案、資料庫是空的、`-wal` 較新、已有值不覆寫、全新安裝後第二次啟動仍為 nil）。驗證：執行 `UserDataChangeTrackerTests`，「應記錄」與「`-wal` 較新」的案例如預期失敗，其餘案例在空介面下本來就會通過
- [x] 2.2 實作「用使用者資料變動時間判斷是否備份」中的記錄部分：只有使用者資料存檔成功才更新 `lastChangeDate`。驗證：`UserDataChangeTrackerTests` 的存檔案例通過
- [x] 2.3 實作「升級時以檔案時間設定初始值」：`LocalDBService` 的 `init` 在載入資料庫之前讀取檔案時間，載入後呼叫 `seedIfNeeded` 並開始監聽 `viewContext`，還原重新載入時不重複執行。驗證：`UserDataChangeTrackerTests` 的初始值案例通過
- [x] 2.4 在 `DefaultICloudBackupService` 加上 `lastUserDataChange` 與 `withStoreWritesPaused` 參數（行為先不變），`FakeBackupDestination` 加上寫入時執行的 hook，並把既有測試改為設定變動時間；`test_manualBackupNow_writesImmediately` 改為在 hook 內比對收到的檔案內容。驗證：`ICloudBackupServiceTests` 可編譯
- [x] 2.5 滿足 "Change detection covers user data only" 與「沒有變動時間就不自動備份」（"A device without user data does not overwrite the snapshot"）。先加測試並確認失敗：檔案較新但使用者資料沒變、變動時間為 nil 且從未備份過。驗證：`ICloudBackupServiceTests` 通過
- [x] 2.6 實作「備份時間記錄在開始複製之前」與「複製資料庫時擋住寫入」，滿足 "Periodic iCloud snapshot backup" 的備份途中變動與存檔情境，自動與手動備份皆適用。先寫測試並確認失敗：寫入 iCloud 期間推進時鐘並變動資料後下次會備份；資料庫的複製發生在 `withStoreWritesPaused` 內而 iCloud 寫入在外；寫入失敗時暫存已刪除。驗證：`ICloudBackupServiceTests` 通過

## 3. 歷程清除

- [x] 3.1 實作「啟動時清除全部歷程」，滿足 "Store history does not accumulate across launches"：先在 `LocalDBServiceCrashFixesTests` 用開啟 `NSPersistentHistoryTrackingKey` 的暫存 SQLite 資料庫寫測試，並用自建的 tracker 監聽該 context；先斷言存交易後 `lastChangeDate` 前進且查得到歷程，清除後查不到先前的歷程、資料與 `lastChangeDate` 不變。確認失敗後實作 `purgePersistentHistory()`，由 `AppDelegate` 啟動時呼叫。驗證：`LocalDBServiceCrashFixesTests` 通過

## 4. 整體驗證

- [x] 4.1 完整測試套件全部通過。驗證：`xcodebuild test` 結果為 0 個失敗
- [x] 4.2 在另建的模擬器確認正式接線：列表價格乘上持股等於統計分頁市值；只有報價更新時 `lastChangeDate` 不變；在 App 內改清單名稱、新增交易、移除股票後 `lastChangeDate` 都前進；結束 App 並記下兩個檔案的時間後，清掉 tracker 的兩個 `UserDefaults` 值模擬升級，啟動後等於先前記下的檔案時間；重新安裝後第一次與第二次啟動都沒有 `lastChangeDate`；重新啟動後 `ACHANGE` 表不再保留先前的紀錄。驗證：畫面截圖與查詢模擬器的資料庫及 `UserDefaults`
