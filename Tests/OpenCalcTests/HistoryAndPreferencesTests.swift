// SPDX-License-Identifier: GPL-3.0-only
// HistoryAndPreferencesTests.swift - Persistence, migration, themes, and text sizing tests

import XCTest
import SwiftUI
@testable import OpenCalcCore

final class HistoryAndPreferencesTests: XCTestCase {

    private func makeIsolatedDefaults() -> UserDefaults {
        let suiteName = "com.maureranton.opencalc.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
        return defaults
    }

    func testHistoryStoreRoundTripAndTrim() {
        let defaults = makeIsolatedDefaults()
        let store = HistoryStore(defaults: defaults)

        let items: [HistoryItem] = [
            HistoryItem(calculation: "1+1", result: "2", time: "1700000000000", id: "id1"),
            HistoryItem(calculation: "2+2", result: "4", time: "1700000001000", id: "id2"),
            HistoryItem(calculation: "3+3", result: "6", time: "1700000002000", id: "id3")
        ]
        store.save(items, maxSize: 2)

        let loaded = store.load()
        XCTAssertEqual(loaded.count, 2)
        XCTAssertEqual(loaded.map { $0.id }, ["id2", "id3"])

        XCTAssertEqual(store.item(withId: "id2")?.calculation, "2+2")
        var updated = loaded[0]
        updated.result = "40"
        store.updateItem(updated, maxSize: 50)
        XCTAssertEqual(store.item(withId: "id2")?.result, "40")

        store.clear()
        XCTAssertTrue(store.load().isEmpty)
    }

    func testHistoryDeleteInheritsTimeWhenNextIsEmpty() {
        let defaults = makeIsolatedDefaults()
        let store = HistoryStore(defaults: defaults)
        let items = [
            HistoryItem(calculation: "1+1", result: "2", time: "1700000000000", id: "a"),
            HistoryItem(calculation: "2+2", result: "4", time: "", id: "b")
        ]
        store.save(items, maxSize: 50)
        let after = store.remove(at: 0, maxSize: 50)
        XCTAssertEqual(after.count, 1)
        XCTAssertEqual(after[0].time, "1700000000000")
    }

    func testHistoryItemRelativeTimeAndBuckets() {
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        let todayDate = Date(timeIntervalSince1970: 1_700_000_000 - 5000)
        let yesterdayDate = Date(timeIntervalSince1970: 1_700_000_000 - 86400 * 1.5)
        let lastWeekDate = Date(timeIntervalSince1970: 1_700_000_000 - 86400 * 8)
        let lastYearDate = Date(timeIntervalSince1970: 1_700_000_000 - 86400 * 400)

        let today = HistoryItem(calculation: "1", result: "1", time: "\(Int64(todayDate.timeIntervalSince1970 * 1000))", id: "1")
        let yesterday = HistoryItem(calculation: "2", result: "2", time: "\(Int64(yesterdayDate.timeIntervalSince1970 * 1000))", id: "2")
        let lastWeek = HistoryItem(calculation: "3", result: "3", time: "\(Int64(lastWeekDate.timeIntervalSince1970 * 1000))", id: "3")
        let lastYear = HistoryItem(calculation: "4", result: "4", time: "\(Int64(lastYearDate.timeIntervalSince1970 * 1000))", id: "4")

        XCTAssertEqual(HistoryDateFormatter.relativeSpanString(for: todayDate, relativeTo: now), "Today")
        XCTAssertEqual(HistoryDateFormatter.relativeSpanString(for: yesterdayDate, relativeTo: now), "Yesterday")
        XCTAssertTrue(HistoryDateFormatter.relativeSpanString(for: lastWeekDate, relativeTo: now).contains("week"))
        XCTAssertTrue(HistoryDateFormatter.relativeSpanString(for: lastYearDate, relativeTo: now).contains("year"))
        XCTAssertFalse(today.relativeTimeLabel.isEmpty)
        XCTAssertFalse(yesterday.relativeTimeLabel.isEmpty)
        XCTAssertTrue(HistoryDateFormatter.sameDateBucket(today, today, relativeTo: now))
        XCTAssertFalse(HistoryDateFormatter.sameDateBucket(today, yesterday, relativeTo: now))
    }

    func testPreferencesDefaultsAndPersistence() {
        let defaults = makeIsolatedDefaults()
        let prefs = AppPreferences(defaults: defaults)

        XCTAssertEqual(prefs.theme, -1)
        XCTAssertEqual(prefs.forceDayNight, DayNightMode.unspecified.rawValue)
        XCTAssertTrue(prefs.vibrationMode)
        XCTAssertEqual(prefs.scientificMode, ScientificModeType.notActive.rawValue)
        XCTAssertFalse(prefs.useRadiansByDefault)
        XCTAssertFalse(prefs.preventPhoneFromSleepingMode)
        XCTAssertEqual(prefs.historySize, "50")
        XCTAssertEqual(prefs.numberPrecision, "10")
        XCTAssertFalse(prefs.numberIntoScientificNotation)
        XCTAssertTrue(prefs.longClickToCopyValue)
        XCTAssertTrue(prefs.addModuloButton)
        XCTAssertFalse(prefs.splitParenthesisButton)
        XCTAssertTrue(prefs.deleteHistoryOnSwipe)
        XCTAssertTrue(prefs.autoSaveCalculationWithoutEqualButton)
        XCTAssertFalse(prefs.moveBackButtonLeft)
        XCTAssertEqual(prefs.numberingSystem, 0)
        XCTAssertTrue(prefs.showOnLockScreen)

        prefs.theme = AppThemeIndex.amoledTheme
        prefs.forceDayNight = DayNightMode.dark.rawValue
        prefs.vibrationMode = false
        prefs.scientificModeType = .active
        prefs.useRadiansByDefault = true
        prefs.historySizeInt = 100
        prefs.numberPrecisionInt = 15
        prefs.numberingSystemEnum = .indian
        prefs.splitParenthesisButton = true
        prefs.moveBackButtonLeft = true

        let prefsReloaded = AppPreferences(defaults: defaults)
        XCTAssertEqual(prefsReloaded.theme, AppThemeIndex.amoledTheme)
        XCTAssertEqual(prefsReloaded.forceDayNight, DayNightMode.dark.rawValue)
        XCTAssertFalse(prefsReloaded.vibrationMode)
        XCTAssertEqual(prefsReloaded.scientificModeType, .active)
        XCTAssertTrue(prefsReloaded.useRadiansByDefault)
        XCTAssertEqual(prefsReloaded.historySizeInt, 100)
        XCTAssertEqual(prefsReloaded.numberPrecisionInt, 15)
        XCTAssertEqual(prefsReloaded.numberingSystemEnum, .indian)
        XCTAssertTrue(prefsReloaded.splitParenthesisButton)
        XCTAssertTrue(prefsReloaded.moveBackButtonLeft)
    }

    func testScientificModeMigratorBooleanAndInvalidValues() {
        let defaults = makeIsolatedDefaults()
        let key = PreferencesKeys.scientificMode

        // Boolean true -> ACTIVE (1)
        defaults.set(true, forKey: key)
        let migratedTrue = ScientificModePreferenceMigrator.migrateScientificMode(defaults: defaults, key: key)
        XCTAssertEqual(migratedTrue, ScientificModeType.active.rawValue)

        // Boolean false -> NOT_ACTIVE (0)
        defaults.set(false, forKey: key)
        let migratedFalse = ScientificModePreferenceMigrator.migrateScientificMode(defaults: defaults, key: key)
        XCTAssertEqual(migratedFalse, ScientificModeType.notActive.rawValue)

        // Valid int passthrough
        defaults.set(2, forKey: key)
        let existing = ScientificModePreferenceMigrator.migrateScientificMode(defaults: defaults, key: key)
        XCTAssertEqual(existing, ScientificModeType.off.rawValue)

        // Invalid string -> OFF (2)
        defaults.set("invalid", forKey: key)
        let reset = ScientificModePreferenceMigrator.migrateScientificMode(defaults: defaults, key: key)
        XCTAssertEqual(reset, ScientificModeType.off.rawValue)
    }

    func testThemeResolverAllStyles() {
        let defaults = makeIsolatedDefaults()
        let prefs = AppPreferences(defaults: defaults)

        ThemeResolver.apply(style: .system, to: prefs)
        XCTAssertEqual(prefs.theme, AppThemeIndex.materialYouTheme)
        XCTAssertEqual(ThemeResolver.resolvedColorScheme(preferences: prefs, systemScheme: .dark), .dark)
        XCTAssertEqual(ThemeResolver.resolvedColorScheme(preferences: prefs, systemScheme: .light), .light)

        ThemeResolver.apply(style: .light, to: prefs)
        XCTAssertEqual(ThemeResolver.resolvedColorScheme(preferences: prefs, systemScheme: .dark), .light)
        XCTAssertEqual(ThemeResolver.palette(preferences: prefs, systemScheme: .dark), .light)

        ThemeResolver.apply(style: .dark, to: prefs)
        XCTAssertEqual(ThemeResolver.resolvedColorScheme(preferences: prefs, systemScheme: .light), .dark)
        XCTAssertEqual(ThemeResolver.palette(preferences: prefs, systemScheme: .light), .dark)

        ThemeResolver.apply(style: .amoled, to: prefs)
        XCTAssertEqual(ThemeResolver.resolvedColorScheme(preferences: prefs, systemScheme: .light), .dark)
        XCTAssertEqual(ThemeResolver.palette(preferences: prefs, systemScheme: .light), .amoled)
        XCTAssertEqual(ThemeResolver.themeNameFromPreferences(prefs), "Amoled")
    }

    func testTextSizeAdjusterBounds() {
        XCTAssertEqual(
            TextSizeAdjuster.bounds(orientation: .portrait, screenSize: .normal, textType: .input),
            TextSizeBounds(minSize: 35, maxSize: 55)
        )
        XCTAssertEqual(
            TextSizeAdjuster.bounds(orientation: .portrait, screenSize: .normal, textType: .output),
            TextSizeBounds(minSize: 25, maxSize: 40)
        )
        XCTAssertEqual(
            TextSizeAdjuster.bounds(orientation: .landscape, screenSize: .large, textType: .input),
            TextSizeBounds(minSize: 55, maxSize: 95)
        )
        XCTAssertEqual(
            TextSizeAdjuster.bounds(orientation: .landscape, screenSize: .normal, textType: .output),
            TextSizeBounds(minSize: 20, maxSize: 30)
        )
        let adjusted = TextSizeAdjuster.adjustedFontSize(
            textLength: 100,
            containerWidth: 120,
            bounds: TextSizeBounds(minSize: 20, maxSize: 55)
        )
        XCTAssertEqual(adjusted, 20)
    }
}
