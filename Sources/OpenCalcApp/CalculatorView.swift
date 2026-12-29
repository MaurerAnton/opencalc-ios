// SPDX-License-Identifier: GPL-3.0-only
// CalculatorView.swift - Main calculator screen (portrait + landscape, history drawer, menu)

import SwiftUI
import OpenCalcCore
#if canImport(UIKit)
import UIKit
#endif

struct CalculatorView: View {
    @ObservedObject var viewModel: CalculatorViewModel
    @Environment(\.themePalette) private var palette
    @Environment(\.colorScheme) private var colorScheme
    @State private var showSettings = false
    @State private var showAbout = false
    @State private var showDonation = false
    @State private var showClearHistoryConfirm = false
    @State private var copiedBannerText: String? = nil

    var body: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height
            ZStack {
                palette.background.ignoresSafeArea()

                if isLandscape {
                    landscapeLayout(size: geo.size)
                } else {
                    portraitLayout(size: geo.size)
                }
            }
        }
        .onChange(of: viewModel.hapticPulse) { _ in
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
        .sheet(isPresented: $showSettings) {
            SettingsView(viewModel: viewModel)
                .environment(\.themePalette, palette)
                .environment(\.colorScheme, colorScheme)
        }
        .sheet(isPresented: $showAbout) {
            AboutView()
                .environment(\.themePalette, palette)
                .environment(\.colorScheme, colorScheme)
        }
        .sheet(isPresented: $showDonation) {
            DonationView()
                .environment(\.themePalette, palette)
                .environment(\.colorScheme, colorScheme)
        }
        .confirmationDialog("Clear history?", isPresented: $showClearHistoryConfirm, titleVisibility: .visible) {
            Button("Clear history", role: .destructive) {
                viewModel.clearHistory()
            }
            Button("Cancel", role: .cancel) {}
        }
        .overlay(alignment: .bottom) {
            if let text = copiedBannerText {
                Text("Copied: \(text)")
                    .font(.footnote)
                    .foregroundColor(palette.background)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .background(Capsule().fill(palette.textPrimary.opacity(0.9)))
                    .padding(.bottom, 16)
                    .transition(.opacity)
            }
        }
    }

    // MARK: - Portrait Layout

    private func portraitLayout(size: CGSize) -> some View {
        VStack(spacing: 0) {
            // Top bar with DEG/RAD indicator & menu button
            HStack {
                if viewModel.scientificControlsVisible && viewModel.isScientificModeExpanded {
                    Text(viewModel.degreeBadgeLabel)
                        .font(.system(size: 20, weight: .medium, design: .rounded))
                        .foregroundColor(palette.textTertiary)
                        .accessibilityIdentifier("label_degree_badge")
                }
                Spacer()
                Menu {
                    Button {
                        if viewModel.history.isEmpty {
                            copiedBannerText = "History is already empty"
                            autoClearBanner()
                        } else {
                            showClearHistoryConfirm = true
                        }
                    } label: {
                        Label("Clear history", systemImage: "trash")
                    }
                    .accessibilityIdentifier("menu_clear_history")

                    Button {
                        showSettings = true
                    } label: {
                        Label("Settings", systemImage: "gearshape")
                    }
                    .accessibilityIdentifier("menu_settings")

                    Button {
                        showAbout = true
                    } label: {
                        Label("About", systemImage: "info.circle")
                    }
                    .accessibilityIdentifier("menu_about")

                    Button {
                        showDonation = true
                    } label: {
                        Label("Support us", systemImage: "heart")
                    }
                    .accessibilityIdentifier("menu_donate")
                } label: {
                    Image(systemName: "ellipsis")
                        .rotationEffect(.degrees(90))
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundColor(palette.textPrimary)
                        .frame(width: 44, height: 44, alignment: .center)
                }
                .accessibilityIdentifier("btn_menu")
            }
            .padding(.horizontal, 8)
            .padding(.top, 4)
            .frame(height: 44)

            // Expression display
            displayArea(isLandscape: false)
                .frame(height: max(size.height * 0.22, 150))

            // Divider between display and keypad/history
            Rectangle()
                .fill(palette.foreground.opacity(0.55))
                .frame(height: 1)

            // Main panel: either keypad (expanded) or history drawer
            ZStack {
                KeypadView(viewModel: viewModel)
                    .opacity(viewModel.isHistoryExpanded ? 0 : 1)
                    .allowsHitTesting(!viewModel.isHistoryExpanded)

                if viewModel.isHistoryEnabled {
                    VStack(spacing: 0) {
                        if viewModel.isHistoryExpanded {
                            HistoryPanelView(viewModel: viewModel)
                                .frame(maxHeight: .infinity)
                        } else {
                            Spacer()
                            HistoryPanelView(viewModel: viewModel)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Landscape Layout

    private func landscapeLayout(size: CGSize) -> some View {
        VStack(spacing: 0) {
            HStack {
                Text(viewModel.degreeBadgeLabel)
                    .font(.system(size: 16, weight: .medium, design: .rounded))
                    .foregroundColor(palette.textTertiary)
                    .accessibilityIdentifier("label_degree_badge")
                Spacer()
                Menu {
                    Button {
                        if viewModel.history.isEmpty {
                            copiedBannerText = "History is already empty"
                            autoClearBanner()
                        } else {
                            showClearHistoryConfirm = true
                        }
                    } label: {
                        Label("Clear history", systemImage: "trash")
                    }
                    Button {
                        showSettings = true
                    } label: {
                        Label("Settings", systemImage: "gearshape")
                    }
                    Button {
                        showAbout = true
                    } label: {
                        Label("About", systemImage: "info.circle")
                    }
                    Button {
                        showDonation = true
                    } label: {
                        Label("Support us", systemImage: "heart")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                        .rotationEffect(.degrees(90))
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(palette.textPrimary)
                        .frame(width: 36, height: 30)
                }
                .accessibilityIdentifier("btn_menu")
            }
            .padding(.horizontal, 10)
            .frame(height: 30)

            displayArea(isLandscape: true)
                .frame(height: max(size.height * 0.24, 68))

            Rectangle()
                .fill(palette.foreground.opacity(0.55))
                .frame(height: 1)

            ZStack {
                KeypadView(viewModel: viewModel)
                    .opacity(viewModel.isHistoryExpanded ? 0 : 1)
                    .allowsHitTesting(!viewModel.isHistoryExpanded)

                if viewModel.isHistoryEnabled {
                    VStack(spacing: 0) {
                        if viewModel.isHistoryExpanded {
                            HistoryPanelView(viewModel: viewModel)
                                .frame(maxHeight: .infinity)
                        } else {
                            Spacer()
                            HistoryPanelView(viewModel: viewModel)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Display Area

    private func displayArea(isLandscape: Bool) -> some View {
        GeometryReader { geo in
            VStack(alignment: .trailing, spacing: 4) {
                // Expression input field
                Button(action: {
                    // Moves cursor to end on tap when equal was last action
                    if inputLength > 0 {
                        viewModel.cursorPosition = inputLength
                    }
                }) {
                    Text(viewModel.inputText.isEmpty ? " " : viewModel.inputText)
                        .font(.system(size: isLandscape ? 36 : 48, weight: .medium, design: .rounded))
                        .foregroundColor(viewModel.isError ? palette.errorColor : palette.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.25)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.horizontal, 12)
                        .padding(.top, isLandscape ? 6 : 14)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .accessibilityIdentifier("display_input")

                // Live preview / final result display
                Button(action: {
                    if !viewModel.resultText.isEmpty {
                        UIPasteboard.general.string = viewModel.resultText
                        copiedBannerText = viewModel.resultText
                        autoClearBanner()
                    }
                }) {
                    Text(viewModel.resultText.isEmpty ? " " : viewModel.resultText)
                        .font(.system(size: isLandscape ? 24 : 32, weight: .medium, design: .rounded))
                        .foregroundColor(viewModel.isError ? palette.errorColor : palette.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.3)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.horizontal, 12)
                        .padding(.bottom, 4)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PlainButtonStyle())
                .simultaneousGesture(
                    LongPressGesture(minimumDuration: 0.45).onEnded { _ in
                        if viewModel.preferences.longClickToCopyValue && !viewModel.resultText.isEmpty {
                            UIPasteboard.general.string = viewModel.resultText
                            copiedBannerText = viewModel.resultText
                            autoClearBanner()
                        }
                    }
                )
                .accessibilityIdentifier("display_result")
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            .background(palette.foreground)
            .accessibilityIdentifier("display_area")
        }
    }

    private var inputLength: Int {
        viewModel.inputText.count
    }

    private func autoClearBanner() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation {
                copiedBannerText = nil
            }
        }
    }
}
