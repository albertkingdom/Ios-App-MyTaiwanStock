## Purpose

Shows followed stock quotes in Home Screen and Lock Screen widgets without opening the app. It concentrates refreshes in Taiwan trading hours and keeps the last known quote when a request fails.

## ADDED Requirements

### Requirement: Lock Screen quote widget

The system SHALL offer a Lock Screen widget for one stock in the rectangular and inline styles.

The rectangular style SHALL show the stock number and name, the current price, the price change with its percentage, and the quote time. The inline style SHALL show the stock number, the current price, and the percentage. A rise SHALL be marked with "▲", a fall with "▼", and an unchanged price with no mark. The change and the percentage SHALL have no minus sign. Apart from the marks, the numbers SHALL match the stock list.

A price that cannot be read or is not above zero SHALL count as missing. When a quote has no usable price, the widget SHALL show yesterday's reference price and "-" for the change. When only the reference price is missing, it SHALL show the price and "-" for the change. When both are missing, it SHALL show "-" for both. The mark SHALL follow the change as displayed, so a change displayed as zero has no mark.

#### Scenario: Displayed text

- **WHEN** the widget shows a quote on the day of the quote
- **THEN** its text SHALL follow the defined table

##### Example: quote text

| Stock | Price | Yesterday | Quote time | Rectangular lines | Inline |
| ----- | ----- | --------- | ---------- | ----------------- | ------ |
| 2330 台積電 | 2120 | 2065 | 13:30:00 | "2330 台積電", "2120.00", "▲55.00 2.663% 收盤" | "2330 2120.00 ▲2.663%" |
| 1213 大飲 | 6.35 | 6.88 | 10:20:05 | "1213 大飲", "6.35", "▼0.53 7.703% 10:20" | "1213 6.35 ▼7.703%" |
| 2330 台積電 | 2065 | 2065 | 10:20:05 | "2330 台積電", "2065.00", "0.00 0.000% 10:20" | "2330 2065.00 0.000%" |
| 2330 台積電 | none usable | 2065 | 09:00:10 | "2330 台積電", "2065.00", "- 09:00" | "2330 2065.00 -" |
| 2330 台積電 | 2120 | 0 | 10:20:05 | "2330 台積電", "2120.00", "- 10:20" | "2330 2120.00 -" |
| 2330 台積電 | 0 | - | 10:20:05 | "2330 台積電", "-", "- 10:20" | "2330 - -" |

### Requirement: Quote time in widgets

Widgets SHALL show the time of the quote, not the time of the refresh. A quote from today SHALL show its hour and minute, or "收盤" from 13:30. A quote from an earlier day SHALL also show its month and day. The text SHALL change at midnight Asia/Taipei without a refresh. When the date or the time of a quote is empty or cannot be read, no time SHALL be shown. The Home Screen widget SHALL show the earliest quote time among its stocks.

#### Scenario: Quote time text

- **WHEN** a widget shows a quote on 2026-12-29
- **THEN** the time text SHALL follow the defined table

##### Example: time text

| Quote date | Quote time | Text |
| ---------- | ---------- | ---- |
| 2026-12-29 | 10:20:05 | 10:20 |
| 2026-12-29 | 13:30:00 | 收盤 |
| 2026-12-28 | 10:20:05 | 12/28 10:20 |
| 2026-12-28 | 13:30:00 | 12/28 收盤 |
| empty | 13:30:00 | no time |

#### Scenario: Weekend after the close

- **WHEN** a widget last refreshed on Friday 2026-12-25 at 13:35 and is viewed on Saturday
- **THEN** its time text SHALL be "12/25 收盤"

### Requirement: Choose the stock of the Lock Screen widget

The user SHALL be able to choose the stock from the stocks of all watchlists. When none is chosen, the widget SHALL show the first stock of the current watchlist, ordered by stock number. A chosen stock SHALL stay in the widget after it is removed from every watchlist. When no stock is available, the Lock Screen widget and the Home Screen widget SHALL show "請在 App 加入股票".

#### Scenario: Stock from another watchlist

- **WHEN** the current watchlist holds "2330" and another watchlist holds "6488"
- **THEN** both SHALL be offered as choices

#### Scenario: No stock chosen

- **WHEN** no stock is chosen and the current watchlist holds "2330" and "0050"
- **THEN** the widget SHALL show "0050"

#### Scenario: Chosen stock no longer followed

- **WHEN** the user chose "6488" and later removes it from every watchlist
- **THEN** the widget SHALL still show "6488"

### Requirement: Refresh widgets during trading hours

Home Screen and Lock Screen widgets SHALL request their next refresh from the current Asia/Taipei time and the outcome of the last load. The trading session is every weekday from 09:00 and before 13:30.

A load SHALL count as failed when at least one stock that needed a request received no new quote, including an empty response, even when a stored quote is shown. A load that did not fail SHALL count as outdated when it has at least one quote and every quote is dated an earlier day.

- In the session, the next refresh SHALL be 10 minutes later, or 13:35 when 10 minutes later is 13:30 or after.
- In the session, when the load is outdated, the next refresh SHALL be 60 minutes later, but no later than 13:35.
- On a weekday from 13:30 and before 13:35, the next refresh SHALL be 13:35.
- On a weekday from 13:35 and before 18:00, when the load failed, the next refresh SHALL be 30 minutes later.
- In every other case, the next refresh SHALL be 09:01 on the next weekday, which is the same day before 09:00.

#### Scenario: Next refresh

- **WHEN** a widget finishes loading
- **THEN** its next refresh SHALL follow the defined rules

##### Example: refresh times

| Now (Asia/Taipei) | Load | Next refresh |
| ----------------- | ---- | ------------ |
| Tuesday 08:59 | any | Tuesday 09:01 |
| Tuesday 09:01 | quotes dated today | Tuesday 09:11 |
| Tuesday 10:00 | failed | Tuesday 10:10 |
| Tuesday 09:01 | failed, showing quotes stored on Monday | Tuesday 09:11 |
| Tuesday 10:00 | no stock to show | Tuesday 10:10 |
| Tuesday 13:19 | quotes dated today | Tuesday 13:29 |
| Tuesday 13:20 | quotes dated today | Tuesday 13:35 |
| Tuesday 13:32 | quotes dated today | Tuesday 13:35 |
| Tuesday 13:35 | quotes dated today | Wednesday 09:01 |
| Tuesday 13:35 | failed | Tuesday 14:05 |
| Tuesday 13:35 | empty response | Tuesday 14:05 |
| Tuesday 18:00 | failed | Wednesday 09:01 |
| Friday 13:35 | quotes dated today | Monday 09:01 |
| Saturday 10:00 | any | Monday 09:01 |
| Tuesday 10:00 (market holiday) | quotes dated Monday | Tuesday 11:00 |
| Tuesday 13:00 (market holiday) | quotes dated Monday | Tuesday 13:35 |

### Requirement: Query quotes only when stored quotes are not current

On a weekday from 09:00 and before 13:35, a widget SHALL use a stored quote without a request only when it was received in the last 2 minutes and not before 09:00 on that day. At any other time, a widget SHALL use a stored quote without a request only when it was received after the most recent weekday 13:35. Otherwise the widget SHALL request the quote. A stored quote whose receipt time is more than 1 minute in the future SHALL be ignored. One load SHALL send at most one request for all its stocks, repeated once when it fails, with a limit of 8 seconds each.

#### Scenario: Reload in the evening

- **WHEN** a widget is reloaded on Tuesday at 21:00 and its quotes were received on Tuesday at 13:36
- **THEN** it SHALL NOT send a request

#### Scenario: Closing price not yet loaded

- **WHEN** a widget is reloaded on Tuesday at 21:00 and its quotes were received on Tuesday at 13:20
- **THEN** it SHALL send a request

#### Scenario: Just after the session

- **WHEN** a widget is reloaded on Tuesday at 13:33 and its quotes were received on Tuesday at 13:22
- **THEN** it SHALL send a request

#### Scenario: Quote received before the opening

- **WHEN** a widget is reloaded on Tuesday at 09:00:30 and its quotes were received on Tuesday at 08:59:40
- **THEN** it SHALL send a request

#### Scenario: Weekend

- **WHEN** a widget is reloaded on Sunday and its quotes were received on Friday at 13:36
- **THEN** it SHALL NOT send a request

### Requirement: Keep the last quote when a request fails

When a request fails or its response lacks a stock, the widget SHALL keep showing the stored quote of that stock with its own quote time, until that quote is deleted. When no quote is stored, the widget SHALL show the stock number with "-".

#### Scenario: Request fails during the session

- **WHEN** a quote from 10:20 is stored and the request at 10:30 fails twice
- **THEN** the widget SHALL show the stored price with "10:20"

#### Scenario: Response lacks one stock

- **WHEN** the Home Screen widget shows three stocks and the response holds two of them
- **THEN** the third SHALL keep its stored quote

### Requirement: Placed widgets never show sample prices

Sample prices SHALL appear only in the widget gallery and in placeholders that the system redacts. When the system asks for a snapshot of a placed widget, the widget SHALL show its own stocks with their stored quotes, without a request.

#### Scenario: Snapshot of a placed widget

- **WHEN** the system asks for a snapshot of a Lock Screen widget set to "6488", and a quote of 578.00 is stored
- **THEN** the snapshot SHALL show "6488" with "578.00"

#### Scenario: Snapshot without a stored quote

- **WHEN** the system asks for a snapshot of a Lock Screen widget set to "6488", and no quote is stored
- **THEN** the snapshot SHALL show "6488" with "-"

### Requirement: App provides quotes and followed stocks to widgets

The app SHALL store the quotes of every successful list request for the widgets. At launch and whenever it leaves the active state, the app SHALL store the stocks of all watchlists and SHALL ask the system to reload the widgets after everything has been stored. A stored quote SHALL be replaced only by one received later. Stored quotes older than 7 days SHALL be deleted.

#### Scenario: Lock the phone after viewing the list

- **WHEN** the stock list loads "2330" at 10:24 and the user locks the phone at 10:25
- **THEN** the widgets showing "2330" SHALL be reloaded and SHALL use the quote from 10:24 without a request

#### Scenario: Widget finishes with an older quote

- **WHEN** the app has stored a quote received at 10:24:30 and a widget then stores one received at 10:24:10
- **THEN** the quote received at 10:24:30 SHALL remain

### Requirement: Home Screen widget keeps its placement and colors

The Home Screen widget SHALL keep its medium size and SHALL show the first three stocks of the current watchlist, ordered by stock number. Widgets placed before the update SHALL keep working. A rise SHALL be red, a fall green, and an unchanged price the normal text color.

#### Scenario: Unchanged price

- **WHEN** a stock's price equals its reference price
- **THEN** its change SHALL show "0.00" in the normal text color

#### Scenario: App updated with a widget in place

- **WHEN** the user updates the app while the Home Screen widget is placed
- **THEN** the widget SHALL keep showing quotes without being added again
