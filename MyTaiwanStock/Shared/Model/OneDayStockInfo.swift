//
//  OneDayStockInfo.swift
//  MyTaiwanStock
//
//  Created by Albert Lin on 2021/10/3.
//
import Combine
import Foundation

struct OneDayStockInfo: Codable {
    var msgArray: [OneDayStockInfoDetail]
}

struct OneDayStockInfoDetail: Codable {
    var stockNo: String //代號
    var open: String //開盤
    var low: String //最低
    var high: String //最高
    var fullName: String //公司全名
    var current: String //當盤成交價
    var shortName: String //公司簡稱
    var yesterDayPrice: String //昨日收盤
    var time: String //報價時間
    var date: String //報價日期 yyyyMMdd
    var bidPrices: String //買進五檔，以 _ 分隔
    var askPrices: String //賣出五檔，以 _ 分隔
    var lastTrade: LastTrade? //當天最後一筆成交
    /// current 是用買賣價估的，不是實際成交價
    private(set) var isPriceEstimated = false
    
    struct LastTrade: Codable {
        var price: String

        enum CodingKeys: String, CodingKey {
            case price = "z"
        }
    }

    enum CodingKeys: String, CodingKey {
        case stockNo = "c"
        case open = "o"
        case low = "l"
        case high = "h"
        case fullName = "nf"
        case current = "z"
        case shortName = "n"
        case yesterDayPrice = "y"
        case time = "t"
        case date = "d"
        case bidPrices = "b"
        case askPrices = "a"
        case lastTrade = "trade"
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // stockNo 是必要欄位，如果沒有就應該拋出錯誤
        stockNo = try container.decode(String.self, forKey: .stockNo)
        
        // 其他欄位使用 decodeIfPresent，解析失敗時使用預設值
        open = try container.decodeIfPresent(String.self, forKey: .open) ?? "0"
        low = try container.decodeIfPresent(String.self, forKey: .low) ?? "0"
        high = try container.decodeIfPresent(String.self, forKey: .high) ?? "0"
        fullName = try container.decodeIfPresent(String.self, forKey: .fullName) ?? ""
        current = try container.decodeIfPresent(String.self, forKey: .current) ?? "0"
        shortName = try container.decodeIfPresent(String.self, forKey: .shortName) ?? ""
        yesterDayPrice = try container.decodeIfPresent(String.self, forKey: .yesterDayPrice) ?? "0"
        time = try container.decodeIfPresent(String.self, forKey: .time) ?? ""
        date = try container.decodeIfPresent(String.self, forKey: .date) ?? ""
        bidPrices = try container.decodeIfPresent(String.self, forKey: .bidPrices) ?? ""
        askPrices = try container.decodeIfPresent(String.self, forKey: .askPrices) ?? ""
        // 只是補充資料，格式不符時不能讓整筆報價解析失敗
        lastTrade = try? container.decodeIfPresent(LastTrade.self, forKey: .lastTrade)
    }
}

extension OneDayStockInfoDetail {
    /// 盤中最近一次撮合沒有成交時，API 的成交價會是 "-"。
    /// 依序改用 API 附的最後一筆成交價、同一天上一次查到的成交價、最佳一檔買賣價的中間價；都沒有時維持原值。
    func fillingMissingPrice(from previous: OneDayStockInfoDetail?) -> OneDayStockInfoDetail {
        // 今天還沒有成交前，五檔只是試撮的委託，不能當成現價
        guard Self.price(current) == nil, Self.price(open) != nil else { return self }

        var filled = self
        if let lastTrade, Self.price(lastTrade.price) != nil {
            filled.current = lastTrade.price
        } else if let previous, previous.date == date, !previous.isPriceEstimated,
           Self.price(previous.current) != nil {
            filled.current = previous.current
        } else if let quote = bestQuotePrice {
            filled.current = String(quote)
            filled.isPriceEstimated = true
        }
        return filled
    }

    /// 漲跌停時只有單邊有報價，直接用那一邊。
    private var bestQuotePrice: Float? {
        let bid = Self.bestPrice(in: bidPrices)
        let ask = Self.bestPrice(in: askPrices)
        if let bid, let ask {
            return (bid + ask) / 2
        }
        return bid ?? ask
    }

    /// 市價委託會以 0 列在第一檔，要略過。
    private static func bestPrice(in prices: String) -> Float? {
        prices.split(separator: "_").lazy.compactMap { price(String($0)) }.first
    }

    private static func price(_ text: String) -> Float? {
        guard let value = Float(text), value > 0 else { return nil }
        return value
    }
}
