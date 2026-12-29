// SPDX-License-Identifier: GPL-3.0-only
// Preferences.swift - App preferences, keys, scientific mode, and migrator ported from OpenCalc

import Foundation

public enum PreferencesKeys {
    public static let theme = "darkempire78.opencalculator.THEME"
    public static let forceDayNight = "darkempire78.opencalculator.FORCE_DAY_NIGHT"
    public static let vibrationMode = "darkempire78.opencalculator.KEY_VIBRATION_STATUS"
    public static let history = "darkempire78.opencalculator.HISTORY_ELEMENTS"
    public static let preventPhoneFromSleeping = "darkempire78.opencalculator.PREVENT_PHONE_FROM_SLEEPING"
    public static let historySize = "darkempire78.opencalculator.HISTORY_SIZE"
    public static let scientificMode = "darkempire78.opencalculator.SCIENTIFIC_MODE_ENABLED_BY_DEFAULT"
    public static let useRadiansByDefault = "darkempire78.opencalculator.RADIANS_INSTEAD_OF_DEGREES_BY_DEFAULT"
    public static let numberPrecision = "darkempire78.opencalculator.NUMBER_PRECISION"
    public static let scientificNotation = "darkempire78.opencalculator.WRITE_NUMBER_INTO_SCIENTIC_NOTATION"
    public static let longClickToCopyValue = "darkempire78.opencalculator.LONG_CLICK_TO_COPY_VALUE"
    public static let addModuloButton = "darkempire78.opencalculator.ADD_MODULO_BUTTON"
    public static let splitParenthesisButton = "darkempire78.opencalculator.SPLIT_PARENTHESIS_BUTTON"
    public static let deleteHistoryOnSwipe = "darkempire78.opencalculator.DELETE_HISTORY_ELEMENT_ON_SWIPE"
    public static let autoSaveWithoutEqual = "darkempire78.opencalculator.AUTO_SAVE_CALCULATION_WITHOUT_EQUAL_BUTTON"
    public static let moveBackButtonLeft = "darkempire78.opencalculator.MOVE_BACK_BUTTON_LEFT"
    public static let numberingSystem = "darkempire78.opencalculator.NUMBERING_SYSTEM"
    public static let showOnLockScreen = "darkempire78.opencalculator.KEY_SHOW_ON_LOCK_SCREEN"
}

public enum ScientificModeType: Int, Codable, CaseIterable, Sendable {
    case notActive = 0
    case active = 1
    case off = 2

    public var description: String {
        switch self {
        case .notActive:
            return "Deactivate scientific mode"
        case .active:
            return "Activate scientific mode"
        case .off:
            return "Hide scientific mode"
        }
    }

    public static func fromInt(_ value: Int) -> ScientificModeType {
        switch value {
        case 0: return .notActive
        case 1: return .active
        default: return .off
        }
    }

    public static func getDescription(value: Int) -> String {
        fromInt(value).description
    }
}

public enum DayNightMode: Int, Codable, Sendable {
    case unspecified = -2
    case followSystem = -1
    case light = 1
    case dark = 2
}

public enum AppThemeIndex {
    public static let defaultTheme = 0
    public static let amoledTheme = 1
    public static let materialYouTheme = 2
}

public enum ThemeStyleOption: Int, CaseIterable, Identifiable, Sendable {
    case system = 0
    case light = 1
    case dark = 2
    case amoled = 3

    public var id: Int { rawValue }

    public var title: String {
        switch self {
        case .system: return "System"
        case .light: return "Light"
        case .dark: return "Dark"
        case .amoled: return "Amoled"
        }
    }
}

public struct HistorySizeOption: Identifiable, Equatable, Sendable {
    public let value: Int
    public let label: String
    public var id: Int { value }
    public static let all: [HistorySizeOption] = [
        HistorySizeOption(value: 0, label: "0"),
        HistorySizeOption(value: 10, label: "10"),
        HistorySizeOption(value: 20, label: "20"),
        HistorySizeOption(value: 50, label: "50"),
        HistorySizeOption(value: 100, label: "100"),
        HistorySizeOption(value: 200, label: "200"),
        HistorySizeOption(value: 500, label: "500"),
        HistorySizeOption(value: 1000, label: "1000"),
        HistorySizeOption(value: -1, label: "∞")
    ]
}

public struct PrecisionOption: Identifiable, Equatable, Sendable {
    public let value: Int
    public let label: String
    public var id: Int { value }
    public static let all: [PrecisionOption] = [
        PrecisionOption(value: 0, label: "0"),
        PrecisionOption(value: 1, label: "1"),
        PrecisionOption(value: 2, label: "2"),
        PrecisionOption(value: 3, label: "3"),
        PrecisionOption(value: 4, label: "4"),
        PrecisionOption(value: 5, label: "5"),
        PrecisionOption(value: 6, label: "6"),
        PrecisionOption(value: 7, label: "7"),
        PrecisionOption(value: 8, label: "8"),
        PrecisionOption(value: 9, label: "9"),
        PrecisionOption(value: 10, label: "10"),
        PrecisionOption(value: 11, label: "11"),
        PrecisionOption(value: 12, label: "12"),
        PrecisionOption(value: 13, label: "13"),
        PrecisionOption(value: 14, label: "14"),
        PrecisionOption(value: 15, label: "15"),
        PrecisionOption(value: 16, label: "16"),
        PrecisionOption(value: 17, label: "17"),
        PrecisionOption(value: 18, label: "18"),
        PrecisionOption(value: 19, label: "19"),
        PrecisionOption(value: 20, label: "20"),
        PrecisionOption(value: 25, label: "25"),
        PrecisionOption(value: 30, label: "30"),
        PrecisionOption(value: 40, label: "40"),
        PrecisionOption(value: 50, label: "50"),
        PrecisionOption(value: 75, label: "75"),
        PrecisionOption(value: 100, label: "100"),
        PrecisionOption(value: 1000, label: "∞")
    ]
}

public enum ScientificModePreferenceMigrator {
    public static func migrateScientificMode(defaults: UserDefaults, key: String = PreferencesKeys.scientificMode) -> Int {
        let raw = defaults.object(forKey: key)
        guard let raw = raw else {
            return saveMigratedValue(defaults: defaults, key: key, value: ScientificModeType.notActive.rawValue)
        }
        if let num = raw as? NSNumber {
            let objCType = String(cString: num.objCType)
            if objCType == "c" || objCType == "B" {
                let ordinal = num.boolValue
                    ? ScientificModeType.active.rawValue
                    : ScientificModeType.notActive.rawValue
                return saveMigratedValue(defaults: defaults, key: key, value: ordinal)
            } else if let intVal = raw as? Int {
                if ScientificModeType.fromInt(intVal).rawValue == intVal {
                    return intVal
                } else {
                    return resetToDefault(defaults: defaults, key: key)
                }
            }
        }
        return resetToDefault(defaults: defaults, key: key)
    }

    public static func getCurrentMode(defaults: UserDefaults, key: String = PreferencesKeys.scientificMode) -> ScientificModeType {
        let raw = defaults.object(forKey: key)
        if let intVal = raw as? Int {
            return ScientificModeType.fromInt(intVal)
        }
        return .off
    }

    private static func saveMigratedValue(defaults: UserDefaults, key: String, value: Int) -> Int {
        defaults.removeObject(forKey: key)
        defaults.set(value, forKey: key)
        return value
    }

    private static func resetToDefault(defaults: UserDefaults, key: String) -> Int {
        saveMigratedValue(defaults: defaults, key: key, value: ScientificModeType.off.rawValue)
    }
}

public final class AppPreferences {

    public let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let migrated = ScientificModePreferenceMigrator.migrateScientificMode(defaults: defaults)
        if defaults.object(forKey: PreferencesKeys.scientificMode) == nil {
            defaults.set(migrated, forKey: PreferencesKeys.scientificMode)
        }
    }

    public var theme: Int {
        get { defaults.object(forKey: PreferencesKeys.theme) as? Int ?? -1 }
        set { defaults.set(newValue, forKey: PreferencesKeys.theme) }
    }

    public var forceDayNight: Int {
        get { defaults.object(forKey: PreferencesKeys.forceDayNight) as? Int ?? DayNightMode.unspecified.rawValue }
        set { defaults.set(newValue, forKey: PreferencesKeys.forceDayNight) }
    }

    public var vibrationMode: Bool {
        get {
            if defaults.object(forKey: PreferencesKeys.vibrationMode) == nil { return true }
            return defaults.bool(forKey: PreferencesKeys.vibrationMode)
        }
        set { defaults.set(newValue, forKey: PreferencesKeys.vibrationMode) }
    }

    public var scientificMode: Int {
        get { defaults.object(forKey: PreferencesKeys.scientificMode) as? Int ?? ScientificModeType.notActive.rawValue }
        set { defaults.set(newValue, forKey: PreferencesKeys.scientificMode) }
    }

    public var scientificModeType: ScientificModeType {
        get { ScientificModeType.fromInt(scientificMode) }
        set { scientificMode = newValue.rawValue }
    }

    public var useRadiansByDefault: Bool {
        get {
            if defaults.object(forKey: PreferencesKeys.useRadiansByDefault) == nil { return false }
            return defaults.bool(forKey: PreferencesKeys.useRadiansByDefault)
        }
        set { defaults.set(newValue, forKey: PreferencesKeys.useRadiansByDefault) }
    }

    public var preventPhoneFromSleepingMode: Bool {
        get {
            if defaults.object(forKey: PreferencesKeys.preventPhoneFromSleeping) == nil { return false }
            return defaults.bool(forKey: PreferencesKeys.preventPhoneFromSleeping)
        }
        set { defaults.set(newValue, forKey: PreferencesKeys.preventPhoneFromSleeping) }
    }

    public var historySize: String {
        get { defaults.string(forKey: PreferencesKeys.historySize) ?? "50" }
        set { defaults.set(newValue, forKey: PreferencesKeys.historySize) }
    }

    public var historySizeInt: Int {
        get { Int(historySize) ?? 50 }
        set { historySize = String(newValue) }
    }

    public var numberPrecision: String {
        get { defaults.string(forKey: PreferencesKeys.numberPrecision) ?? "10" }
        set { defaults.set(newValue, forKey: PreferencesKeys.numberPrecision) }
    }

    public var numberPrecisionInt: Int {
        get { Int(numberPrecision) ?? 10 }
        set { numberPrecision = String(newValue) }
    }

    public var numberIntoScientificNotation: Bool {
        get {
            if defaults.object(forKey: PreferencesKeys.scientificNotation) == nil { return false }
            return defaults.bool(forKey: PreferencesKeys.scientificNotation)
        }
        set { defaults.set(newValue, forKey: PreferencesKeys.scientificNotation) }
    }

    public var longClickToCopyValue: Bool {
        get {
            if defaults.object(forKey: PreferencesKeys.longClickToCopyValue) == nil { return true }
            return defaults.bool(forKey: PreferencesKeys.longClickToCopyValue)
        }
        set { defaults.set(newValue, forKey: PreferencesKeys.longClickToCopyValue) }
    }

    public var addModuloButton: Bool {
        get {
            if defaults.object(forKey: PreferencesKeys.addModuloButton) == nil { return true }
            return defaults.bool(forKey: PreferencesKeys.addModuloButton)
        }
        set { defaults.set(newValue, forKey: PreferencesKeys.addModuloButton) }
    }

    public var splitParenthesisButton: Bool {
        get {
            if defaults.object(forKey: PreferencesKeys.splitParenthesisButton) == nil { return false }
            return defaults.bool(forKey: PreferencesKeys.splitParenthesisButton)
        }
        set { defaults.set(newValue, forKey: PreferencesKeys.splitParenthesisButton) }
    }

    public var deleteHistoryOnSwipe: Bool {
        get {
            if defaults.object(forKey: PreferencesKeys.deleteHistoryOnSwipe) == nil { return true }
            return defaults.bool(forKey: PreferencesKeys.deleteHistoryOnSwipe)
        }
        set { defaults.set(newValue, forKey: PreferencesKeys.deleteHistoryOnSwipe) }
    }

    public var autoSaveCalculationWithoutEqualButton: Bool {
        get {
            if defaults.object(forKey: PreferencesKeys.autoSaveWithoutEqual) == nil { return true }
            return defaults.bool(forKey: PreferencesKeys.autoSaveWithoutEqual)
        }
        set { defaults.set(newValue, forKey: PreferencesKeys.autoSaveWithoutEqual) }
    }

    public var moveBackButtonLeft: Bool {
        get {
            if defaults.object(forKey: PreferencesKeys.moveBackButtonLeft) == nil { return false }
            return defaults.bool(forKey: PreferencesKeys.moveBackButtonLeft)
        }
        set { defaults.set(newValue, forKey: PreferencesKeys.moveBackButtonLeft) }
    }

    public var numberingSystem: Int {
        get { defaults.object(forKey: PreferencesKeys.numberingSystem) as? Int ?? 0 }
        set { defaults.set(newValue, forKey: PreferencesKeys.numberingSystem) }
    }

    public var numberingSystemEnum: NumberingSystem {
        get { NumberingSystem.fromValue(numberingSystem) }
        set { numberingSystem = newValue.rawValue }
    }

    public var showOnLockScreen: Bool {
        get {
            if defaults.object(forKey: PreferencesKeys.showOnLockScreen) == nil { return true }
            return defaults.bool(forKey: PreferencesKeys.showOnLockScreen)
        }
        set { defaults.set(newValue, forKey: PreferencesKeys.showOnLockScreen) }
    }

    public func getHistory() -> [HistoryItem] {
        HistoryStore(defaults: defaults, key: PreferencesKeys.history).load()
    }

    public func saveHistory(_ history: [HistoryItem]) {
        HistoryStore(defaults: defaults, key: PreferencesKeys.history).save(history, maxSize: historySizeInt)
    }

    public func getHistoryElement(id: String) -> HistoryItem? {
        getHistory().first { $0.id == id }
    }

    public func updateHistoryElement(_ item: HistoryItem) {
        var items = getHistory()
        if let idx = items.firstIndex(where: { $0.id == item.id }) {
            items[idx] = item
            saveHistory(items)
        }
    }
}
