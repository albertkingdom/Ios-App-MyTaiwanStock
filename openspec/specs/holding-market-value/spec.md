# holding-market-value Specification

## Purpose

Defines how the statistics tab values the user's holdings, and how the locally stored stock price it relies on is kept up to date from the quotes shown in the stock list.

## Requirements

### Requirement: Market value uses the latest price shown in the stock list

The app SHALL store the price shown in the stock list for each stock whenever the list receives quotes, and the statistics tab SHALL compute the market value of a holding as the number of shares held multiplied by that stored price. The stored price SHALL be updated for the stock in every list that contains it. This requirement covers holdings whose stock is in at least one list; a stock that is in no list has no stored price.

#### Scenario: Quote received for a newly added stock

- **GIVEN** a stock whose stored price is 0
- **WHEN** the stock list receives a quote for it
- **AND** the user opens the statistics tab
- **THEN** the holding SHALL be listed with its shares multiplied by the quoted price

##### Example: market value from bought and sold shares

| Stock | Stored price | Bought | Sold | Quoted price | Market value |
| ----- | ------------ | ------ | ---- | ------------ | ------------ |
| 2330  | 0            | 1000   | 400  | 2100         | 1260000      |
| 0050  | 80           | 100    | 0    | 95.5         | 9550         |

#### Scenario: Stock is in more than one list

- **GIVEN** the same stock in two lists with different stored prices
- **WHEN** the stock list receives a quote for it
- **THEN** both stored prices SHALL equal the quoted price

---
### Requirement: Stored price is kept when there is no valid price

The app SHALL NOT change a stored price when the price shown for that stock is not a number greater than 0, or when the app has received no quote for that stock since it was launched.

#### Scenario: No valid price in the response

- **WHEN** the stock list receives a response in which a stock has no usable price
- **THEN** the stored price of that stock SHALL stay unchanged

##### Example: values that do not overwrite the stored price

| Stored price | Quote in the response                    | Stored price afterwards |
| ------------ | ---------------------------------------- | ----------------------- |
| 2100         | trade price "-" and previous close "-"   | 2100                    |
| 80           | trade price "0.0000"                     | 80                      |
| 200          | stock absent and never quoted            | 200                     |

---
### Requirement: Unchanged prices are not saved

The app SHALL save the local store after receiving quotes only when at least one stored price changed.

#### Scenario: The same quotes are received again

- **GIVEN** the stored prices already equal the quoted prices
- **WHEN** the stock list receives the quotes again
- **THEN** the app SHALL NOT save the local store
