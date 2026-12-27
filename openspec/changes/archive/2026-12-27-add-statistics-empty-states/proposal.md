## Why

統計分頁沒有東西可畫時，原本會顯示空白的圓餅圖和空列表，再跳出英文提示「Please add some invest history!」，按下後把人帶回列表。使用者看不出原因，全部賣出或只有股利紀錄的人也因此不方便查看股利。

## What Changes

- 沒有交易也沒有股利紀錄時，整頁改為佔位圖：插圖、「還沒有交易紀錄」，以及如何新增紀錄的說明。
- 沒有交易但有股利紀錄時，只有庫存頁顯示同樣的佔位內容，「庫存／股利」切換保留，股利看得到。
- 有交易但全部賣出時，庫存頁顯示「目前沒有持股」，切換同樣保留。
- 後兩種情況收起圓餅圖，把空間讓給下方列表。
- 上述三種情況不再跳出英文提示。
- 庫存與股利列表避開側邊的分頁列（iPhone Duo 闔上時）。

## Non-Goals

- 不處理「有持股但本機沒有現價」：報價沒有寫回本機是另一個 bug，會獨立修復。在那之前，這種情況維持原本的畫面與英文提示。
- 不改圓餅圖與列表的計算方式和樣式。
- 佔位圖只提供說明，不放按鈕，也不直接開啟新增畫面。
- 分頁停留在畫面上時不監聽資料變動；重新進入分頁時才更新。

## Capabilities

### New Capabilities

- `portfolio-statistics`: 統計分頁在沒有資產可畫時顯示什麼，以及版面如何隨之調整。

### Modified Capabilities

(none)

## Impact

- Affected specs: `openspec/specs/portfolio-statistics/spec.md`（新增）
- Affected code:
  - New: `MyTaiwanStock/Assets.xcassets/StatisticEmpty.imageset/Contents.json`（與同目錄三張圖）、`MyTaiwanStockTests/Screens/Statistics/StatisticEmptyStateTests.swift`
  - Modified: `MyTaiwanStock/Screens/Statistics/ViewController/StatisticViewController.swift`、`MyTaiwanStock/Screens/Statistics/ViewModel/StatisticViewModel.swift`、`MyTaiwanStock/Base.lproj/Main.storyboard`、`Localizable.xcstrings`、`MyTaiwanStock.xcodeproj/project.pbxproj`
  - Removed: (none)
