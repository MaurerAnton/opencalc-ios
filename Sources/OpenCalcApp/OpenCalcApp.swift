// SPDX-License-Identifier: GPL-3.0-only
// OpenCalcApp.swift - Main application entry point

import SwiftUI
import UIKit
import OpenCalcCore

@main
struct OpenCalcApp: App {
    @StateObject private var viewModel: CalculatorViewModel
    @Environment(\.scenePhase) private var scenePhase

    init() {
        if ProcessInfo.processInfo.arguments.contains("-UITestingReset") {
            let defaults = UserDefaults.standard
            for key in [
                "darkempire78.opencalculator.THEME",
                "darkempire78.opencalculator.FORCE_DAY_NIGHT",
                "darkempire78.opencalculator.KEY_VIBRATION_STATUS",
                "darkempire78.opencalculator.HISTORY_ELEMENTS",
                "darkempire78.opencalculator.PREVENT_PHONE_FROM_SLEEPING",
                "darkempire78.opencalculator.HISTORY_SIZE",
                "darkempire78.opencalculator.SCIENTIFIC_MODE_ENABLED_BY_DEFAULT",
                "darkempire78.opencalculator.RADIANS_INSTEAD_OF_DEGREES_BY_DEFAULT",
                "darkempire78.opencalculator.NUMBER_PRECISION",
                "darkempire78.opencalculator.WRITE_NUMBER_INTO_SCIENTIC_NOTATION",
                "darkempire78.opencalculator.LONG_CLICK_TO_COPY_VALUE",
                "darkempire78.opencalculator.ADD_MODULO_BUTTON",
                "darkempire78.opencalculator.SPLIT_PARENTHESIS_BUTTON",
                "darkempire78.opencalculator.DELETE_HISTORY_ELEMENT_ON_SWIPE",
                "darkempire78.opencalculator.AUTO_SAVE_CALCULATION_WITHOUT_EQUAL_BUTTON",
                "darkempire78.opencalculator.MOVE_BACK_BUTTON_LEFT",
                "darkempire78.opencalculator.NUMBERING_SYSTEM",
                "darkempire78.opencalculator.KEY_SHOW_ON_LOCK_SCREEN"
            ] {
                defaults.removeObject(forKey: key)
            }
        }
        _viewModel = StateObject(wrappedValue: CalculatorViewModel())
    }

    var body: some Scene {
        WindowGroup {
            RootCalculatorContainer(viewModel: viewModel)
                .onChange(of: scenePhase) { phase in
                    if phase == .active {
                        viewModel.reloadHistory()
                    }
                }
        }
    }
}

struct RootCalculatorContainer: View {
    @ObservedObject var viewModel: CalculatorViewModel
    @Environment(\.colorScheme) private var systemColorScheme
    @AppStorage("darkempire78.opencalculator.THEME") private var storedTheme: Int = -1
    @AppStorage("darkempire78.opencalculator.FORCE_DAY_NIGHT") private var storedForceDayNight: Int = -2
    @AppStorage("darkempire78.opencalculator.PREVENT_PHONE_FROM_SLEEPING") private var preventSleep: Bool = false

    private var resolvedScheme: ColorScheme {
        ThemeResolver.resolvedColorScheme(preferences: viewModel.preferences, systemScheme: systemColorScheme)
    }

    private var palette: ThemePalette {
        ThemeResolver.palette(preferences: viewModel.preferences, systemScheme: systemColorScheme)
    }

    var body: some View {
        CalculatorView(viewModel: viewModel)
            .environmentObject(viewModel)
            .environment(\.themePalette, palette)
            .preferredColorScheme(resolvedScheme)
            .onAppear {
                UIApplication.shared.isIdleTimerDisabled = preventSleep
                viewModel.reloadFromPreferences()
            }
            .onChange(of: preventSleep) { newValue in
                UIApplication.shared.isIdleTimerDisabled = newValue
            }
            .onChange(of: storedTheme) { _ in
                viewModel.reloadFromPreferences()
            }
            .onChange(of: storedForceDayNight) { _ in
                viewModel.reloadFromPreferences()
            }
    }
}

private struct ThemePaletteKey: EnvironmentKey {
    static let defaultValue: ThemePalette = .light
}

extension EnvironmentValues {
    var themePalette: ThemePalette {
        get { self[ThemePaletteKey.self] }
        set { self[ThemePaletteKey.self] = newValue }
    }
}
