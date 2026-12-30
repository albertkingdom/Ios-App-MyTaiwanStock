# portfolio-statistics Specification

## Purpose

The portfolio-statistics capability is the statistics tab: a chart and a list of the stocks the user currently holds, and a list of dividends. It defines what the tab shows when there is no holding to chart, so the user learns why and can still reach the dividend records.

## Requirements

### Requirement: Decide the empty state from the stored records

The statistics tab SHALL read the stored trade and dividend records each time it appears, and SHALL choose exactly one state from them. The number of shares held of a stock SHALL be its bought shares minus its sold shares. A stock SHALL count as held when that number is greater than 0, whether or not its current price is known. The tab SHALL NOT show any placeholder before the records have been read.

#### Scenario: State for each combination of records

- **WHEN** the tab appears
- **THEN** its state SHALL match the first row below that applies

##### Example: state table

| Trade records | Dividend records | Any stock held | State |
| --- | --- | --- | --- |
| none | none | no | no records |
| none | cash or stock dividend | no | only dividends |
| buy 1000 and sell 1000 of 0050 | any | no | no holdings |
| sell 1000 of 0050 without a buy | any | no | no holdings |
| 0050 fully sold, buy 1000 of 2330 | any | yes | holdings |
| buy 1000 of 0050 without a known price | any | yes | holdings |

#### Scenario: Records change between two visits

- **WHEN** the user adds the first trade record, by hand or from a screenshot, and returns to the tab
- **THEN** the tab SHALL leave the no records state
- **AND** deleting every record and returning to the tab SHALL bring that state back


<!-- @trace
source: add-statistics-empty-states
updated: 2026-12-27
code:
  - Localizable.xcstrings
  - MyTaiwanStock/Base.lproj/Main.storyboard
  - MyTaiwanStock/Assets.xcassets/StatisticEmpty.imageset/Contents.json
  - MyTaiwanStock/Screens/Statistics/ViewController/StatisticViewController.swift
  - MyTaiwanStock/Screens/Statistics/ViewModel/StatisticViewModel.swift
tests:
  - MyTaiwanStockTests/Screens/Statistics/StatisticEmptyStateTests.swift
-->

---
### Requirement: Placeholder when there are no records

In the no records state the statistics tab SHALL hide the chart, the inventory and dividend switch and both lists, and SHALL show one placeholder with an illustration, the title 「還沒有交易紀錄」 and a message that explains how to add a trade by hand and by screenshot import. The tab SHALL NOT present the reminder alert.

#### Scenario: New user opens the tab

- **WHEN** the user opens the tab with no trade and no dividend records
- **THEN** the placeholder SHALL be the only content of the tab
- **AND** no alert SHALL appear


<!-- @trace
source: add-statistics-empty-states
updated: 2026-12-27
code:
  - Localizable.xcstrings
  - MyTaiwanStock/Base.lproj/Main.storyboard
  - MyTaiwanStock/Assets.xcassets/StatisticEmpty.imageset/Contents.json
  - MyTaiwanStock/Screens/Statistics/ViewController/StatisticViewController.swift
  - MyTaiwanStock/Screens/Statistics/ViewModel/StatisticViewModel.swift
tests:
  - MyTaiwanStockTests/Screens/Statistics/StatisticEmptyStateTests.swift
-->

---
### Requirement: Dividends stay reachable without holdings

In the only dividends state and in the no holdings state the statistics tab SHALL keep the inventory and dividend switch and the dividend list usable, and SHALL show a placeholder on the inventory page only. The title SHALL be 「還沒有交易紀錄」 in the only dividends state and 「目前沒有持股」 in the no holdings state. The tab SHALL hide the chart and give its space to the lists, and SHALL NOT present the reminder alert.

#### Scenario: Everything has been sold

- **WHEN** every recorded stock has been sold and the user opens the tab
- **THEN** the inventory page SHALL show 「目前沒有持股」
- **AND** choosing 「股利」 SHALL show the dividend list
- **AND** the lists SHALL be taller than with the chart by the height of the chart

#### Scenario: Only dividends are recorded

- **WHEN** there is a cash dividend of 2500 for 0050 and no trade record
- **THEN** the inventory page SHALL show 「還沒有交易紀錄」
- **AND** choosing 「股利」 SHALL show 0050 with 2500

#### Scenario: Buying again

- **WHEN** the user buys a stock after selling everything and returns to the tab
- **THEN** the chart SHALL return at its original height
- **AND** the inventory page SHALL NOT show a placeholder


<!-- @trace
source: add-statistics-empty-states
updated: 2026-12-27
code:
  - Localizable.xcstrings
  - MyTaiwanStock/Base.lproj/Main.storyboard
  - MyTaiwanStock/Assets.xcassets/StatisticEmpty.imageset/Contents.json
  - MyTaiwanStock/Screens/Statistics/ViewController/StatisticViewController.swift
  - MyTaiwanStock/Screens/Statistics/ViewModel/StatisticViewModel.swift
tests:
  - MyTaiwanStockTests/Screens/Statistics/StatisticEmptyStateTests.swift
-->

---
### Requirement: Placeholders and lists adapt to the display

Placeholder text SHALL follow the system text size, and both the text and the illustration SHALL be legible in light and dark mode. The title and message SHALL be available to VoiceOver. When the available height cannot fit both, the text SHALL be kept and the illustration left out. The lists SHALL stay inside the horizontal safe area, so that a vertical tab bar never covers them.

#### Scenario: Largest text size on the folded iPhone Duo in landscape

- **WHEN** the tab shows a placeholder at the largest accessibility text size on the folded iPhone Duo in landscape
- **THEN** the whole title and message SHALL be visible

#### Scenario: Vertical tab bar on the trailing edge

- **WHEN** a vertical tab bar takes 60 points of the trailing edge
- **THEN** the lists SHALL end at the leading edge of that bar

<!-- @trace
source: add-statistics-empty-states
updated: 2026-12-27
code:
  - Localizable.xcstrings
  - MyTaiwanStock/Base.lproj/Main.storyboard
  - MyTaiwanStock/Assets.xcassets/StatisticEmpty.imageset/Contents.json
  - MyTaiwanStock/Screens/Statistics/ViewController/StatisticViewController.swift
  - MyTaiwanStock/Screens/Statistics/ViewModel/StatisticViewModel.swift
tests:
  - MyTaiwanStockTests/Screens/Statistics/StatisticEmptyStateTests.swift
-->