// SPDX-License-Identifier: GPL-3.0-only
// CalculatorButtonStyles.swift - Reusable keypad and themed button styles

import SwiftUI
import OpenCalcCore

struct CalcButtonStyle: ButtonStyle {
    let backgroundColor: Color
    let textColor: Color
    let isCircle: Bool
    let isCompact: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: isCompact ? 19 : 24, weight: .medium, design: .rounded))
            .foregroundColor(textColor)
            .minimumScaleFactor(0.6)
            .lineLimit(1)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                Group {
                    if isCircle {
                        Circle()
                            .fill(backgroundColor)
                            .opacity(configuration.isPressed ? 0.72 : 1.0)
                    } else {
                        RoundedRectangle(cornerRadius: isCompact ? 6 : 8, style: .continuous)
                            .fill(backgroundColor)
                            .opacity(configuration.isPressed ? 0.72 : 1.0)
                    }
                }
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct FunctionKeyButtonStyle: ButtonStyle {
    let textColor: Color
    let foreground: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .medium, design: .rounded))
            .foregroundColor(textColor)
            .minimumScaleFactor(0.65)
            .lineLimit(1)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(configuration.isPressed ? foreground.opacity(0.5) : Color.clear)
            )
    }
}
