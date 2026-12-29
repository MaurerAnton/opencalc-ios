// SPDX-License-Identifier: GPL-3.0-only
// HistoryPanelView.swift - Sliding history drawer and history item rows

import SwiftUI
import OpenCalcCore
#if canImport(UIKit)
import UIKit
#endif

struct HistoryPanelView: View {
    @ObservedObject var viewModel: CalculatorViewModel
    @Environment(\.themePalette) private var palette

    var body: some View {
        VStack(spacing: 0) {
            // Drag handle bar
            Button(action: {
                withAnimation(.easeInOut(duration: 0.25)) {
                    viewModel.isHistoryExpanded.toggle()
                }
            }) {
                VStack(spacing: 2) {
                    Capsule()
                        .fill(palette.textPrimary.opacity(0.7))
                        .frame(width: 36, height: 4)
                    if !viewModel.isHistoryExpanded && !viewModel.history.isEmpty {
                        Text("Show history (\(viewModel.history.count))")
                            .font(.caption2)
                            .foregroundColor(palette.textSecondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            .accessibilityIdentifier("btn_history_toggle")

            if viewModel.isHistoryExpanded {
                if viewModel.history.isEmpty {
                    Spacer()
                    Text("No History Available")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(palette.textPrimary)
                        .accessibilityIdentifier("label_no_history")
                    Spacer()
                } else {
                    ScrollViewReader { proxy in
                        List {
                            ForEach(Array(viewModel.history.enumerated()), id: \.element.id) { index, item in
                                HistoryRowView(
                                    item: item,
                                    showTime: shouldShowTime(at: index),
                                    isLastInSameDateGroup: isLastInDateGroup(at: index),
                                    longClickToCopy: viewModel.preferences.longClickToCopyValue,
                                    onTapCalculation: {
                                        viewModel.restoreCalculationFromHistory(item)
                                    },
                                    onTapResult: {
                                        viewModel.restoreResultFromHistory(item)
                                    },
                                    onCopyText: { text, label in
                                        UIPasteboard.general.string = text
                                        viewModel.wrappedCopyValue(text, label: label)
                                    }
                                )
                                .listRowInsets(EdgeInsets(top: 0, leading: 8, bottom: 0, trailing: 8))
                                .listRowBackground(palette.historyBackground)
                                .listRowSeparator(.hidden)
                                .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                    if viewModel.preferences.deleteHistoryOnSwipe {
                                        Button(role: .destructive) {
                                            viewModel.deleteHistoryItem(id: item.id)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                        .accessibilityIdentifier("swipe_delete_\(item.id)")
                                    }
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    if viewModel.preferences.deleteHistoryOnSwipe {
                                        Button(role: .destructive) {
                                            viewModel.deleteHistoryItem(id: item.id)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                    }
                                }
                            }
                        }
                        .listStyle(.plain)
                        .scrollContentBackground(.hidden)
                        .background(palette.historyBackground)
                        .id(viewModel.history.count)
                        .onChange(of: viewModel.history.count) { _ in
                            if let lastId = viewModel.history.last?.id {
                                proxy.scrollTo(lastId, anchor: .bottom)
                            }
                        }
                    }
                }
            }
        }
        .background(palette.historyBackground)
        .overlay(
            Rectangle()
                .fill(palette.background)
                .frame(height: 1),
            alignment: .top
        )
        .accessibilityIdentifier("history_panel")
    }

    private func shouldShowTime(at index: Int) -> Bool {
        let item = viewModel.history[index]
        if item.time.isEmpty {
            return false
        }
        if index > 0 {
            let prev = viewModel.history[index - 1]
            if !prev.time.isEmpty && HistoryDateFormatter.sameDateBucket(prev, item) {
                return false
            }
        }
        return true
    }

    private func isLastInDateGroup(at index: Int) -> Bool {
        if index + 1 >= viewModel.history.count {
            return true
        }
        let current = viewModel.history[index]
        let next = viewModel.history[index + 1]
        return !HistoryDateFormatter.sameDateBucket(current, next)
    }
}

struct HistoryRowView: View {
    let item: HistoryItem
    let showTime: Bool
    let isLastInSameDateGroup: Bool
    let longClickToCopy: Bool
    let onTapCalculation: () -> Void
    let onTapResult: () -> Void
    let onCopyText: (String, String) -> Void

    @Environment(\.themePalette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            if showTime && !item.relativeTimeLabel.isEmpty {
                Text(item.relativeTimeLabel)
                    .font(.system(size: 15, weight: .medium, design: .rounded))
                    .foregroundColor(palette.textSecondary)
                    .padding(.horizontal, 6)
                    .padding(.top, 4)
                    .accessibilityIdentifier("history_time_\(item.id)")
            }

            Button(action: onTapCalculation) {
                Text(item.calculation)
                    .font(.system(size: 28, weight: .medium, design: .rounded))
                    .foregroundColor(palette.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .multilineTextAlignment(.trailing)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            .simultaneousGesture(
                LongPressGesture(minimumDuration: 0.45).onEnded { _ in
                    if longClickToCopy {
                        onCopyText(item.calculation, "Copied history calculation")
                    }
                }
            )
            .accessibilityIdentifier("history_calc_\(item.id)")

            Button(action: onTapResult) {
                Text("= \(item.result)")
                    .font(.system(size: 18, weight: .regular, design: .rounded))
                    .foregroundColor(palette.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .multilineTextAlignment(.trailing)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PlainButtonStyle())
            .simultaneousGesture(
                LongPressGesture(minimumDuration: 0.45).onEnded { _ in
                    if longClickToCopy {
                        onCopyText(item.result, "Copied history result")
                    }
                }
            )
            .accessibilityIdentifier("history_res_\(item.id)")

            if isLastInSameDateGroup {
                Rectangle()
                    .fill(palette.foreground.opacity(0.7))
                    .frame(height: 1)
                    .padding(.top, 6)
            } else {
                Spacer().frame(height: 14)
            }
        }
    }
}
