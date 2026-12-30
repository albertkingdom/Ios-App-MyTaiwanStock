## 1. 判斷狀態

- [x] 1.1 實作「Decide the empty state from the stored records」：讀取紀錄後決定無紀錄、只有股利、全部賣出或有持股；讀取前沒有狀態；有持股但沒有現價不算賣出。驗證：`StatisticEmptyStateTests` 的 view model 測試通過。

## 2. 畫面

- [x] 2.1 實作「Placeholder when there are no records」：整頁顯示插圖、標題與新增說明，不跳提示。驗證：`test_no_records_shows_the_placeholder_instead_of_the_reminder_alert` 通過，並在模擬器實際新增與刪除一筆紀錄確認切換。
- [x] 2.2 實作「Dividends stay reachable without holdings」：佔位內容只在庫存頁，收起圓餅圖，股利可切換查看。驗證：`test_dividends_without_trades_stay_reachable`、`test_everything_sold_says_so_and_gives_the_chart_space_to_the_lists` 通過，並在模擬器確認兩種情況。
- [x] 2.3 實作「Placeholders and lists adapt to the display」：深淺色、最大字級、展開與闔上都看得到完整文字，列表避開側邊分頁列。驗證：`test_lists_stay_clear_of_a_trailing_vertical_bar` 通過，並在 iPhone Duo 模擬器截圖確認。

## 3. 規格情境的測試

- [x] 3.1 補上狀態表中還沒有自動化測試的列：只有配股、只有賣出沒有買進、一檔賣光但另一檔仍持有。驗證：`StatisticEmptyStateTests` 新增的三個測試通過，完整測試沒有失敗。
