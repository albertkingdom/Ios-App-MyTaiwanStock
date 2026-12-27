## MODIFIED Requirements

### Requirement: Periodic iCloud snapshot backup

The system SHALL back up the local Core Data store to the iCloud Drive ubiquity container as a periodic snapshot instead of mirroring every write in real time via CloudKit. The system SHALL NOT use `NSPersistentCloudKitContainer` for continuous record-level sync. In this requirement, "local data" means user data as defined in "Change detection covers user data only".

#### Scenario: Backup triggered on app entering background
- **WHEN** the app enters the background
- **AND** local data has changed since the last successful backup
- **AND** at least 1 hour has elapsed since the last successful backup
- **THEN** the system SHALL copy the current Core Data sqlite store to the iCloud Drive ubiquity container within the background execution window
- **AND** the system SHALL update the last-backup timestamp on success

#### Scenario: Backup skipped when throttle window not elapsed
- **WHEN** the app enters the background
- **AND** less than 1 hour has elapsed since the last successful backup
- **THEN** the system SHALL NOT perform a backup

##### Example: throttle boundary
| Time since last backup | Data changed | Backup performed |
| --- | --- | --- |
| 59 minutes | yes | no |
| 60 minutes | yes | yes |
| 61 minutes | no | no |

#### Scenario: Backup check on app launch or foreground
- **WHEN** the app launches or returns to the foreground
- **THEN** the system SHALL evaluate the same throttle and change-detection rules as the background trigger
- **AND** SHALL perform a backup if the conditions are met

#### Scenario: Data changes while a backup is running
- **WHEN** the user changes local data after a backup started copying the store
- **THEN** the system SHALL treat that change as made after the backup
- **AND** the next check after the throttle window SHALL perform a backup

#### Scenario: Store is written while a backup starts
- **WHEN** the app saves to the local store while a backup is copying it
- **THEN** the save SHALL wait until the store files are copied
- **AND** the snapshot SHALL contain the store as it was at one point in time

#### Scenario: Manual backup from Settings
- **WHEN** the user taps "Backup Now" in Settings
- **AND** the device has an active iCloud account
- **THEN** the system SHALL perform a backup immediately regardless of the throttle window
- **AND** SHALL report success to the user only after the snapshot write completes

#### Scenario: Manual backup fails when iCloud is unavailable
- **WHEN** the user taps "Backup Now" in Settings
- **AND** the device has no active iCloud account (`FileManager.default.ubiquityIdentityToken` is `nil`)
- **THEN** the system SHALL NOT perform a backup
- **AND** SHALL surface a failure to the caller (not a silent no-op)
- **AND** the Settings screen SHALL display an error message to the user instead of a success message

## ADDED Requirements

### Requirement: Change detection covers user data only

Automatic backup SHALL decide whether local data has changed from the time user data was last saved, and SHALL NOT use the modification date of the store files for this decision once that time is known. User data is lists, the stocks in each list, trade records and dividend records. A save that changes nothing but stored stock prices SHALL NOT count as a user data change, and a save that fails SHALL NOT count either.

#### Scenario: Only stock prices were saved
- **GIVEN** a backup exists and no user data changed after it
- **WHEN** stock prices are saved
- **AND** the app enters the background 2 hours after that backup
- **THEN** the system SHALL NOT perform a backup

##### Example: what counts as a user data change
| Saved change | Counts |
| --- | --- |
| Stock price updated | no |
| Trade record added | yes |
| Trade record deleted | yes |
| List deleted | yes |
| Stock removed from a list | yes |
| Dividend record added | yes |
| List renamed | yes |
| Stock added to a list | yes |
| Stock price updated and trade record added in one save | yes |

#### Scenario: First run after updating from a version without a recorded change time
- **GIVEN** a store with user data exists and no user data change time was recorded
- **WHEN** the app launches
- **THEN** the system SHALL record, one time only, the later modification date of the main store file and its write-ahead log file as the user data change time

#### Scenario: Updating with an empty store
- **GIVEN** a store without user data exists and no user data change time was recorded
- **WHEN** the app launches
- **THEN** the system SHALL NOT record a user data change time

### Requirement: A device without user data does not overwrite the snapshot

Automatic backup SHALL NOT run on a device on which no user data change was ever recorded. The manual backup from Settings is not affected.

#### Scenario: Fresh install with an existing snapshot
- **GIVEN** an iCloud snapshot exists
- **AND** the app was just installed and has no user data
- **WHEN** the app launches, for the first time or again later
- **THEN** the system SHALL NOT perform an automatic backup
- **AND** the snapshot SHALL stay available for the restore prompt

#### Scenario: First backup of a device with user data
- **GIVEN** user data was changed and no backup was ever made
- **WHEN** the app enters the background
- **THEN** the system SHALL perform a backup

### Requirement: Store history does not accumulate across launches

The app SHALL delete the Core Data persistent history recorded before the current launch each time it launches. Deleting the history SHALL NOT change lists, stocks, trade records or dividend records, and SHALL NOT count as a user data change. When the deletion fails, the app SHALL continue launching.

#### Scenario: History from price updates is removed at launch
- **GIVEN** the store contains history from earlier price updates
- **WHEN** the app launches
- **THEN** that history SHALL be deleted
- **AND** all lists, stocks, trade records and dividend records SHALL be unchanged
