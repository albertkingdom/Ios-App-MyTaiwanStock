//
//  UserDataChangeTracker.swift
//  MyTaiwanStock
//

import CoreData
import Foundation

/// Remembers when the user's own data (lists, their stocks, trades, dividends) was last saved, so the
/// iCloud backup can tell it apart from saves that only store new quotes.
final class UserDataChangeTracker {
    static let lastChangeDateKey = "UserDataChangeTracker.lastChangeDate"
    static let didSeedKey = "UserDataChangeTracker.didSeed"

    private let userDefaults: UserDefaults
    private let clock: BackupClock
    private var observers: [NSObjectProtocol] = []
    /// Whether the save in progress contains user data. Worked out again for every save, so a failed
    /// save does not affect the next one.
    private var isSavingUserData = false

    init(userDefaults: UserDefaults = .standard, clock: BackupClock = SystemBackupClock()) {
        self.userDefaults = userDefaults
        self.clock = clock
    }

    deinit {
        observers.forEach(NotificationCenter.default.removeObserver)
    }

    /// `nil` when no change of user data was ever recorded on this device.
    var lastChangeDate: Date? {
        userDefaults.object(forKey: Self.lastChangeDateKey) as? Date
    }

    /// The later date of the store file and its `-wal` file, where new writes go first.
    static func latestModificationDate(ofStoreAt url: URL) -> Date? {
        let files = SQLiteStoreFileSet(mainURL: url)
        return [files.mainURL, files.walURL]
            .compactMap { try? FileManager.default.attributesOfItem(atPath: $0.path)[.modificationDate] as? Date }
            .max()
    }

    /// Gives a device that updated from a version without this record a starting point. Decided only
    /// once: the store of a fresh install exists from the second launch on, but holds nothing to back up.
    func seedIfNeeded(storeDate: Date?, hasUserData: Bool) {
        guard !userDefaults.bool(forKey: Self.didSeedKey) else { return }
        userDefaults.set(true, forKey: Self.didSeedKey)
        guard lastChangeDate == nil, hasUserData, let storeDate else { return }
        userDefaults.set(storeDate, forKey: Self.lastChangeDateKey)
    }

    /// Observes the context instead of the methods that write, because some of them save it directly.
    func startObserving(_ context: NSManagedObjectContext) {
        observers.forEach(NotificationCenter.default.removeObserver)
        // Without a queue the blocks run synchronously as part of the save.
        observers = [
            NotificationCenter.default.addObserver(
                forName: .NSManagedObjectContextWillSave, object: context, queue: nil
            ) { [weak self, unowned context] _ in
                self?.isSavingUserData = Self.hasUserDataChanges(in: context)
            },
            NotificationCenter.default.addObserver(
                forName: .NSManagedObjectContextDidSave, object: context, queue: nil
            ) { [weak self] _ in
                guard let self, self.isSavingUserData else { return }
                self.isSavingUserData = false
                self.userDefaults.set(self.clock.now(), forKey: Self.lastChangeDateKey)
            },
        ]
    }

    private static func hasUserDataChanges(in context: NSManagedObjectContext) -> Bool {
        if !context.insertedObjects.isEmpty || !context.deletedObjects.isEmpty { return true }
        return context.updatedObjects.contains { object in
            let changedKeys = Set(object.changedValues().keys)
            return object.entity.name == "StockNo"
                ? !changedKeys.isSubset(of: ["currentPrice"])
                : !changedKeys.isEmpty
        }
    }
}
