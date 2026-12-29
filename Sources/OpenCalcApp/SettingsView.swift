// SPDX-License-Identifier: GPL-3.0-only
// SettingsView.swift - Complete settings screen ported from SettingsActivity.kt & root_preferences.xml

import SwiftUI
import OpenCalcCore
#if canImport(UIKit)
import UIKit
#endif

struct SettingsView: View {
    @ObservedObject var viewModel: CalculatorViewModel
    @Environment(\.themePalette) private var palette
    @Environment(\.dismiss) private var dismiss

    @State private var showThemeDialog = false
    @State private var showNumberingDialog = false
    @State private var showScientificDialog = false
    @State private var showHistorySizeDialog = false
    @State private var showPrecisionDialog = false

    // Preference bindings backed by AppPreferences
    @State private var themeTitle: String = ""
    @State private var numberingTitle: String = ""
    @State private var scientificTitle: String = ""
    @State private var vibrationMode: Bool = true
    @State private var useRadiansByDefault: Bool = false
    @State private var splitParenthesisButton: Bool = false
    @State private var addModuloButton: Bool = true
    @State private var showOnLockScreen: Bool = true
    @State private var moveBackButtonLeft: Bool = false
    @State private var numberPrecision: String = "10"
    @State private var scientificNotation: Bool = false
    @State private var historySize: String = "50"
    @State private var deleteHistoryOnSwipe: Bool = true
    @State private var autoSaveWithoutEqual: Bool = true
    @State private var longClickToCopyValue: Bool = true
    @State private var preventPhoneFromSleeping: Bool = false

    private var prefs: AppPreferences { viewModel.preferences }

    var body: some View {
        NavigationStack {
            List {
                // MARK: GENERAL
                Section {
                    Button {
                        // Language info row
                    } label: {
                        settingsRow(
                            icon: "globe",
                            title: "Language",
                            subtitle: Locale.current.localizedString(forIdentifier: Locale.current.identifier) ?? "English"
                        )
                    }
                    .accessibilityIdentifier("settings_language")

                    Button {
                        showThemeDialog = true
                    } label: {
                        settingsRow(icon: "paintpalette", title: "Theme", subtitle: themeTitle)
                    }
                    .accessibilityIdentifier("settings_theme")

                    Button {
                        showNumberingDialog = true
                    } label: {
                        settingsRow(icon: "number", title: "Numbering System", subtitle: numberingTitle)
                    }
                    .accessibilityIdentifier("settings_numbering_system")

                    Toggle(isOn: $vibrationMode) {
                        settingsRow(icon: "iphone.radiowaves.left.and.right", title: "Vibration", subtitle: "Vibrate when a button is pressed")
                    }
                    .tint(palette.buttonSymbol)
                    .accessibilityIdentifier("settings_vibration")

                    Toggle(isOn: $useRadiansByDefault) {
                        settingsRow(icon: "angle", title: "Radians", subtitle: "Use radians instead of degrees by default")
                    }
                    .tint(palette.buttonSymbol)
                    .accessibilityIdentifier("settings_radians")

                    Button {
                        showScientificDialog = true
                    } label: {
                        settingsRow(icon: "function", title: "Scientific mode", subtitle: scientificTitle)
                    }
                    .accessibilityIdentifier("settings_scientific_mode")

                    Toggle(isOn: $splitParenthesisButton) {
                        settingsRow(icon: "arrow.left.arrow.right", title: "Split the parentheses button into two buttons", subtitle: "Remove the \"AC\" button to split the parentheses button into two buttons")
                    }
                    .tint(palette.buttonSymbol)
                    .accessibilityIdentifier("settings_split_parens")

                    Toggle(isOn: $addModuloButton) {
                        settingsRow(icon: "number.circle", title: "Add a modulo button", subtitle: "Replace the \"X²\" button with a modulo button (available when the \"INV\" button is pressed)")
                    }
                    .tint(palette.buttonSymbol)
                    .accessibilityIdentifier("settings_modulo")

                    Toggle(isOn: $showOnLockScreen) {
                        settingsRow(icon: "lock", title: "Show on Lock Screen", subtitle: "Keep the calculator visible on your lock screen for quick and easy access")
                    }
                    .tint(palette.buttonSymbol)
                    .accessibilityIdentifier("settings_lock_screen")

                    Toggle(isOn: $moveBackButtonLeft) {
                        settingsRow(icon: "delete.left", title: "Move Backspace to Left", subtitle: "Move the backspace button to far left in portrait mode")
                    }
                    .tint(palette.buttonSymbol)
                    .accessibilityIdentifier("settings_backspace_left")
                } header: {
                    sectionHeader("GENERAL")
                }

                // MARK: FORMATTING
                Section {
                    Button {
                        showPrecisionDialog = true
                    } label: {
                        settingsRow(icon: "slider.horizontal.3", title: "Number of decimal places", subtitle: numberPrecision)
                    }
                    .accessibilityIdentifier("settings_precision")

                    Toggle(isOn: $scientificNotation) {
                        settingsRow(icon: "e.square", title: "Number into scientific notation", subtitle: "Convert all results to scientific notation")
                    }
                    .tint(palette.buttonSymbol)
                    .accessibilityIdentifier("settings_scientific_notation")
                } header: {
                    sectionHeader("FORMATTING")
                }

                // MARK: HISTORY
                Section {
                    Button {
                        showHistorySizeDialog = true
                    } label: {
                        settingsRow(
                            icon: "clock.arrow.circlepath",
                            title: "Results saved in history",
                            subtitle: historySize == "-1" ? "∞" : historySize
                        )
                    }
                    .accessibilityIdentifier("settings_history_size")

                    Toggle(isOn: $deleteHistoryOnSwipe) {
                        settingsRow(icon: "hand.draw", title: "Allow selective history deletion", subtitle: "Delete specific history element on swipe")
                    }
                    .tint(palette.buttonSymbol)
                    .accessibilityIdentifier("settings_swipe_delete")

                    Toggle(isOn: $autoSaveWithoutEqual) {
                        settingsRow(icon: "auto", title: "Automatically save calculations", subtitle: "Automatically save calculations in history without needing to click the equal button")
                    }
                    .tint(palette.buttonSymbol)
                    .accessibilityIdentifier("settings_auto_save")
                } header: {
                    sectionHeader("HISTORY")
                }

                // MARK: ADVANCED
                Section {
                    Toggle(isOn: $longClickToCopyValue) {
                        settingsRow(icon: "doc.on.doc", title: "Long press to copy value", subtitle: "Long press copies the text of the item instead of selecting it")
                    }
                    .tint(palette.buttonSymbol)
                    .accessibilityIdentifier("settings_long_copy")

                    Toggle(isOn: $preventPhoneFromSleeping) {
                        settingsRow(icon: "moon.zzz", title: "Keep device awake", subtitle: "Prevent device from sleeping while the app is in the foreground")
                    }
                    .tint(palette.buttonSymbol)
                    .accessibilityIdentifier("settings_keep_awake")
                } header: {
                    sectionHeader("ADVANCED")
                }

                // MARK: ABOUT
                Section {
                    Button {
                        dismiss()
                    } label: {
                        settingsRow(icon: "info.circle", title: "About OpenCalc iOS", subtitle: "Version 1.0.0 (GPL-3.0-only)")
                    }
                    .accessibilityIdentifier("settings_about_link")
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(palette.background)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        persistAll()
                        dismiss()
                    }
                    .accessibilityIdentifier("settings_done")
                }
            }
            .onAppear(perform: loadPreferences)
            .onDisappear {
                persistAll()
                viewModel.reloadFromPreferences()
            }
        }
        .confirmationDialog("Select Theme", isPresented: $showThemeDialog, titleVisibility: .visible) {
            ForEach(ThemeStyleOption.allCases) { option in
                Button(option.title) {
                    ThemeResolver.apply(style: option, to: prefs)
                    themeTitle = ThemeResolver.themeNameFromPreferences(prefs)
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Numbering System", isPresented: $showNumberingDialog, titleVisibility: .visible) {
            ForEach(NumberingSystem.allCases, id: \.rawValue) { sys in
                Button(sys.description) {
                    prefs.numberingSystem = sys.rawValue
                    numberingTitle = sys.description
                    viewModel.reloadFromPreferences()
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Scientific Mode", isPresented: $showScientificDialog, titleVisibility: .visible) {
            ForEach(ScientificModeType.allCases, id: \.rawValue) { mode in
                Button(mode.description) {
                    prefs.scientificMode = mode.rawValue
                    scientificTitle = mode.description
                    viewModel.reloadFromPreferences()
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Results saved in history", isPresented: $showHistorySizeDialog, titleVisibility: .visible) {
            ForEach(HistorySizeOption.all) { option in
                Button(option.label) {
                    prefs.historySize = String(option.value)
                    historySize = String(option.value)
                    viewModel.trimHistoryToLimit()
                }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Number of decimal places", isPresented: $showPrecisionDialog, titleVisibility: .visible) {
            ForEach(PrecisionOption.all) { option in
                Button(option.label) {
                    prefs.numberPrecision = String(option.value)
                    numberPrecision = String(option.value)
                }
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundColor(palette.textCategory)
    }

    private func settingsRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(palette.textPrimary)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.body)
                    .foregroundColor(palette.textPrimary)
                if !subtitle.isEmpty {
                    Text(subtitle)
                        .font(.caption)
                        .foregroundColor(palette.textSecondary)
                        .lineLimit(2)
                }
            }
        }
    }

    private func loadPreferences() {
        themeTitle = ThemeResolver.themeNameFromPreferences(prefs)
        numberingTitle = prefs.numberingSystemEnum.description
        scientificTitle = prefs.scientificModeType.description
        vibrationMode = prefs.vibrationMode
        useRadiansByDefault = prefs.useRadiansByDefault
        splitParenthesisButton = prefs.splitParenthesisButton
        addModuloButton = prefs.addModuloButton
        showOnLockScreen = prefs.showOnLockScreen
        moveBackButtonLeft = prefs.moveBackButtonLeft
        numberPrecision = prefs.numberPrecision
        scientificNotation = prefs.numberIntoScientificNotation
        historySize = prefs.historySize
        deleteHistoryOnSwipe = prefs.deleteHistoryOnSwipe
        autoSaveWithoutEqual = prefs.autoSaveCalculationWithoutEqualButton
        longClickToCopyValue = prefs.longClickToCopyValue
        preventPhoneFromSleeping = prefs.preventPhoneFromSleepingMode
    }

    private func persistAll() {
        prefs.vibrationMode = vibrationMode
        prefs.useRadiansByDefault = useRadiansByDefault
        prefs.splitParenthesisButton = splitParenthesisButton
        prefs.addModuloButton = addModuloButton
        prefs.showOnLockScreen = showOnLockScreen
        prefs.moveBackButtonLeft = moveBackButtonLeft
        prefs.numberPrecision = numberPrecision
        prefs.numberIntoScientificNotation = scientificNotation
        prefs.historySize = historySize
        prefs.deleteHistoryOnSwipe = deleteHistoryOnSwipe
        prefs.autoSaveCalculationWithoutEqualButton = autoSaveWithoutEqual
        prefs.longClickToCopyValue = longClickToCopyValue
        prefs.preventPhoneFromSleepingMode = preventPhoneFromSleeping
        UIApplication.shared.isIdleTimerDisabled = preventPhoneFromSleeping
    }
}
