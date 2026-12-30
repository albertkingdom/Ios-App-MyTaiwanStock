//
//  WidgetQuoteStore.swift
//  MyTaiwanStock
//
//  Compiled into the app and the widget extension, so it only depends on Foundation.
//

import Foundation

struct StoredWidgetQuote: Codable {
    var quote: OneDayStockInfoDetail
    /// The price is the middle of the best bid and ask, so it must not be reused as a trade price.
    /// Kept outside `quote` because its coding keys are those of the TWSE response.
    var isPriceEstimated: Bool
    var fetchedAt: Date

    init(quote: OneDayStockInfoDetail, fetchedAt: Date) {
        self.quote = quote
        self.isPriceEstimated = quote.isPriceEstimated
        self.fetchedAt = fetchedAt
    }
}

/// The last quote of each stock, shared by the app and the widgets through the App Group container.
///
/// Every stock has its own file because the app and several widgets can write at the same time.
/// Comparing and writing is not locked across processes: an older quote can win in rare cases, and the
/// next refresh corrects it.
struct WidgetQuoteStore {
    static let appGroupIdentifier = "group.a2006mike.myTaiwanStock"
    static let maximumAge: TimeInterval = 7 * 24 * 60 * 60
    /// A quote received further in the future than this means the clock was changed.
    static let maximumClockSkew: TimeInterval = 60

    private let directory: URL?
    private let now: () -> Date
    private let protection: (URL) throws -> Void

    /// `protection` applies the file protection. Widgets run while the phone is locked, so files must stay
    /// readable then; tests pass their own because the simulator does not implement file protection.
    init(containerURL: URL?, now: @escaping () -> Date = Date.init, protection: ((URL) throws -> Void)? = nil) {
        self.directory = containerURL?.appendingPathComponent("WidgetQuotes", isDirectory: true)
        self.now = now
        self.protection = protection ?? { url in
            try FileManager.default.setAttributes(
                [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication], ofItemAtPath: url.path)
        }
    }

    static func forAppGroup() -> WidgetQuoteStore {
        WidgetQuoteStore(containerURL: FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier))
    }

    func quote(for code: String) -> StoredWidgetQuote? {
        guard let url = fileURL(for: code),
              let data = try? Data(contentsOf: url),
              let stored = try? Self.decoder.decode(StoredWidgetQuote.self, from: data),
              stored.fetchedAt.timeIntervalSince(now()) <= Self.maximumClockSkew
        else { return nil }
        return stored
    }

    /// Replaces the stored quote of the same stock unless that one was received later.
    func save(_ new: StoredWidgetQuote) throws {
        guard let directory, let url = fileURL(for: new.quote.stockNo) else { return }
        if let existing = quote(for: new.quote.stockNo), existing.fetchedAt >= new.fetchedAt { return }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Self.encoder.encode(new).write(to: url, options: .atomic)
        try protection(url)
    }

    func deleteExpired() {
        guard let directory,
              let urls = try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        else { return }
        for url in urls where url.pathExtension == "json" {
            let stored = quote(for: url.deletingPathExtension().lastPathComponent)
            if let stored, now().timeIntervalSince(stored.fetchedAt) <= Self.maximumAge { continue }
            try? FileManager.default.removeItem(at: url)
        }
    }

    private func fileURL(for code: String) -> URL? {
        guard !code.isEmpty, code.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }) else { return nil }
        return directory?.appendingPathComponent(code).appendingPathExtension("json")
    }

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}
