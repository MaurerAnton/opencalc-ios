// SPDX-License-Identifier: GPL-3.0-only
// KeypadView.swift - Calculator keypad (portrait + landscape layouts)

import SwiftUI
import OpenCalcCore

struct KeypadView: View {
    @ObservedObject var viewModel: CalculatorViewModel
    @Environment(\.themePalette) private var palette
    @State private var showZeroPopup = false

    var body: some View {
        GeometryReader { geo in
            let isLandscape = geo.size.width > geo.size.height && geo.size.height < 450
            VStack(spacing: 3) {
                if viewModel.scientificControlsVisible && !isLandscape {
                    scientificRowsPortrait
                }
                if isLandscape {
                    landscapeGrid
                } else {
                    mainKeypadPortrait
                }
            }
            .padding(.horizontal, 6)
            .padding(.top, 4)
            .padding(.bottom, 6)
        }
        .confirmationDialog("Insert zeros", isPresented: $showZeroPopup, titleVisibility: .visible) {
            Button("00") {
                viewModel.appendDoubleZero()
            }
            Button("000") {
                viewModel.appendTripleZero()
            }
            Button("Cancel", role: .cancel) {}
        }
    }

    // MARK: - Portrait Scientific 3-Row Section

    private var scientificRowsPortrait: some View {
        VStack(spacing: 2) {
            // Row 1
            HStack(spacing: 4) {
                functionButton(viewModel.squareButtonLabel, id: "btn_square") {
                    viewModel.squareButton()
                }
                functionButton("π", id: "btn_pi") {
                    viewModel.piButton()
                }
                functionButton("xʸ", id: "btn_exponent") {
                    viewModel.exponentButton()
                }
                functionButton("!", id: "btn_factorial") {
                    viewModel.factorialButton()
                }
                Button {
                    viewModel.scientistModeSwitchButton()
                } label: {
                    Image(systemName: viewModel.isScientificModeExpanded ? "chevron.up.circle.fill" : "chevron.down.circle")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(palette.textPrimary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .accessibilityIdentifier("btn_sci_toggle")
                .frame(maxWidth: .infinity)
            }
            .frame(height: 34)

            if viewModel.isScientificModeExpanded {
                // Row 2
                HStack(spacing: 4) {
                    functionButton(viewModel.degreeButtonLabel, id: "btn_degree") {
                        viewModel.degreeButton()
                    }
                    functionButton(viewModel.sineButtonLabel, id: "btn_sin") {
                        viewModel.sineButton()
                    }
                    functionButton(viewModel.cosineButtonLabel, id: "btn_cos") {
                        viewModel.cosineButton()
                    }
                    functionButton(viewModel.tangentButtonLabel, id: "btn_tan") {
                        viewModel.tangentButton()
                    }
                    Spacer().frame(maxWidth: .infinity)
                }
                .frame(height: 34)

                // Row 3
                HStack(spacing: 4) {
                    functionButton("INV", id: "btn_inv", isHighlighted: viewModel.isInvActive) {
                        viewModel.invButton()
                    }
                    functionButton("e", id: "btn_e") {
                        viewModel.eButton()
                    }
                    functionButton(viewModel.naturalLogarithmButtonLabel, id: "btn_ln") {
                        viewModel.naturalLogarithmButton()
                    }
                    functionButton(viewModel.logarithmButtonLabel, id: "btn_log") {
                        viewModel.logarithmButton()
                    }
                    functionButton(viewModel.log2ButtonLabel, id: "btn_log2") {
                        viewModel.log2Button()
                    }
                }
                .frame(height: 34)
            }
        }
    }

    // MARK: - Portrait Main 4-Column Keypad

    private var mainKeypadPortrait: some View {
        VStack(spacing: 6) {
            // Row 1: AC / ( ) / % / ÷
            HStack(spacing: 6) {
                if viewModel.splitParenthesisButton {
                    mainButton("(", bg: palette.buttonSymbol, id: "btn_lparen") {
                        viewModel.leftParenthesisButton()
                    }
                    mainButton(")", bg: palette.buttonSymbol, id: "btn_rparen") {
                        viewModel.rightParenthesisButton()
                    }
                } else {
                    mainButton("AC", bg: palette.buttonClear, id: "btn_clear") {
                        viewModel.clearButton()
                    }
                    mainButton("(  )", bg: palette.buttonSymbol, id: "btn_parens") {
                        viewModel.parenthesesButton()
                    }
                }
                mainButton("%", bg: palette.buttonSymbol, id: "btn_percent") {
                    viewModel.percentButton()
                }
                mainButton("÷", bg: palette.buttonSymbol, id: "btn_divide") {
                    viewModel.divideButton()
                }
            }

            // Row 2: 7 8 9 ×
            HStack(spacing: 6) {
                digitButton("7", id: "btn_7")
                digitButton("8", id: "btn_8")
                digitButton("9", id: "btn_9")
                mainButton("×", bg: palette.buttonSymbol, id: "btn_multiply") {
                    viewModel.multiplyButton()
                }
            }

            // Row 3: 4 5 6 −
            HStack(spacing: 6) {
                digitButton("4", id: "btn_4")
                digitButton("5", id: "btn_5")
                digitButton("6", id: "btn_6")
                mainButton("−", bg: palette.buttonSymbol, id: "btn_subtract") {
                    viewModel.subtractButton()
                }
            }

            // Row 4: 1 2 3 +
            HStack(spacing: 6) {
                digitButton("1", id: "btn_1")
                digitButton("2", id: "btn_2")
                digitButton("3", id: "btn_3")
                mainButton("+", bg: palette.buttonSymbol, id: "btn_add") {
                    viewModel.addButton()
                }
            }

            // Row 5: 0 / . / ⌫ / = (respecting moveBackButtonLeft)
            bottomRowPortrait
        }
    }

    private var bottomRowPortrait: some View {
        HStack(spacing: 6) {
            if viewModel.moveBackButtonLeft {
                backspaceButton
                zeroDigitButton
                pointButton
                equalsButton
            } else {
                zeroDigitButton
                pointButton
                backspaceButton
                equalsButton
            }
        }
    }

    // MARK: - Landscape 8-Column Scientific Grid

    private var landscapeGrid: some View {
        VStack(spacing: 3) {
            HStack(spacing: 4) {
                smallButton(viewModel.squareButtonLabel, bg: palette.buttonDefault, id: "btn_square") {
                    viewModel.squareButton()
                }
                smallButton("%", bg: palette.buttonDefault, id: "btn_percent") {
                    viewModel.percentButton()
                }
                smallButton("!", bg: palette.buttonDefault, id: "btn_factorial") {
                    viewModel.factorialButton()
                }
                digitButton("7", id: "btn_7")
                digitButton("8", id: "btn_8")
                digitButton("9", id: "btn_9")
                smallButton("÷", bg: palette.buttonSymbol, id: "btn_divide") {
                    viewModel.divideButton()
                }
                if viewModel.splitParenthesisButton {
                    smallButton("(", bg: palette.buttonSymbol, id: "btn_lparen") {
                        viewModel.leftParenthesisButton()
                    }
                } else {
                    smallButton("AC", bg: palette.buttonClear, id: "btn_clear") {
                        viewModel.clearButton()
                    }
                }
            }

            HStack(spacing: 4) {
                if viewModel.scientificControlsVisible {
                    smallButton(viewModel.degreeButtonLabel, bg: palette.buttonDefault, id: "btn_degree") {
                        viewModel.degreeButton()
                    }
                    smallButton("e", bg: palette.buttonDefault, id: "btn_e") {
                        viewModel.eButton()
                    }
                    smallButton("π", bg: palette.buttonDefault, id: "btn_pi") {
                        viewModel.piButton()
                    }
                } else {
                    Color.clear.frame(maxWidth: .infinity)
                    Color.clear.frame(maxWidth: .infinity)
                    Color.clear.frame(maxWidth: .infinity)
                }
                digitButton("4", id: "btn_4")
                digitButton("5", id: "btn_5")
                digitButton("6", id: "btn_6")
                smallButton("×", bg: palette.buttonSymbol, id: "btn_multiply") {
                    viewModel.multiplyButton()
                }
                if viewModel.splitParenthesisButton {
                    smallButton(")", bg: palette.buttonSymbol, id: "btn_rparen") {
                        viewModel.rightParenthesisButton()
                    }
                } else {
                    smallButton("( )", bg: palette.buttonSymbol, id: "btn_parens") {
                        viewModel.parenthesesButton()
                    }
                }
            }

            HStack(spacing: 4) {
                if viewModel.scientificControlsVisible {
                    smallButton("INV", bg: palette.buttonDefault, id: "btn_inv", highlighted: viewModel.isInvActive) {
                        viewModel.invButton()
                    }
                    smallButton(viewModel.naturalLogarithmButtonLabel, bg: palette.buttonDefault, id: "btn_ln") {
                        viewModel.naturalLogarithmButton()
                    }
                    smallButton(viewModel.logarithmButtonLabel, bg: palette.buttonDefault, id: "btn_log") {
                        viewModel.logarithmButton()
                    }
                } else {
                    Color.clear.frame(maxWidth: .infinity)
                    Color.clear.frame(maxWidth: .infinity)
                    Color.clear.frame(maxWidth: .infinity)
                }
                digitButton("1", id: "btn_1")
                digitButton("2", id: "btn_2")
                digitButton("3", id: "btn_3")
                smallButton("−", bg: palette.buttonSymbol, id: "btn_subtract") {
                    viewModel.subtractButton()
                }
                smallButton("^", bg: palette.buttonSymbol, id: "btn_exponent") {
                    viewModel.exponentButton()
                }
            }

            HStack(spacing: 4) {
                if viewModel.scientificControlsVisible {
                    smallButton(viewModel.sineButtonLabel, bg: palette.buttonDefault, id: "btn_sin") {
                        viewModel.sineButton()
                    }
                    smallButton(viewModel.cosineButtonLabel, bg: palette.buttonDefault, id: "btn_cos") {
                        viewModel.cosineButton()
                    }
                    smallButton(viewModel.tangentButtonLabel, bg: palette.buttonDefault, id: "btn_tan") {
                        viewModel.tangentButton()
                    }
                } else {
                    Color.clear.frame(maxWidth: .infinity)
                    Color.clear.frame(maxWidth: .infinity)
                    Color.clear.frame(maxWidth: .infinity)
                }
                zeroDigitButton
                pointButton
                backspaceButton
                smallButton("+", bg: palette.buttonSymbol, id: "btn_add") {
                    viewModel.addButton()
                }
                smallButton("=", bg: palette.buttonEquals, id: "btn_equals") {
                    viewModel.equalsButton()
                }
            }
        }
    }

    // MARK: - Reusable Button Builders

    private func functionButton(
        _ title: String,
        id: String,
        isHighlighted: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 17, weight: .medium, design: .rounded))
                .foregroundColor(isHighlighted ? palette.buttonSymbol : palette.textPrimary)
                .minimumScaleFactor(0.65)
                .lineLimit(1)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .buttonStyle(FunctionKeyButtonStyle(textColor: isHighlighted ? palette.buttonSymbol : palette.textPrimary, foreground: palette.foreground))
        .accessibilityIdentifier(id)
    }

    private func mainButton(
        _ title: String,
        bg: Color,
        id: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
        }
        .buttonStyle(CalcButtonStyle(backgroundColor: bg, textColor: palette.textPrimary, isCircle: true, isCompact: false))
        .accessibilityIdentifier(id)
    }

    private func smallButton(
        _ title: String,
        bg: Color,
        id: String,
        highlighted: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .medium, design: .rounded))
                .foregroundColor(highlighted ? palette.buttonSymbol : palette.textPrimary)
        }
        .buttonStyle(CalcButtonStyle(backgroundColor: bg, textColor: highlighted ? palette.buttonSymbol : palette.textPrimary, isCircle: false, isCompact: true))
        .accessibilityIdentifier(id)
    }

    private func digitButton(_ digit: String, id: String) -> some View {
        Button(action: {
            viewModel.appendDigit(digit)
        }) {
            Text(digit)
        }
        .buttonStyle(CalcButtonStyle(backgroundColor: palette.buttonDefault, textColor: palette.textPrimary, isCircle: true, isCompact: false))
        .accessibilityIdentifier(id)
    }

    private var zeroDigitButton: some View {
        Button(action: {
            viewModel.appendZero()
        }) {
            Text("0")
        }
        .buttonStyle(CalcButtonStyle(backgroundColor: palette.buttonDefault, textColor: palette.textPrimary, isCircle: true, isCompact: false))
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.45).onEnded { _ in
                showZeroPopup = true
            }
        )
        .accessibilityIdentifier("btn_0")
    }

    private var pointButton: some View {
        Button(action: {
            viewModel.pointButton()
        }) {
            Text(".")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundColor(palette.textPrimary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    Circle()
                        .fill(palette.buttonDefault)
                )
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityIdentifier("btn_point")
    }

    private var backspaceButton: some View {
        Button(action: {
            viewModel.backspaceButton()
        }) {
            Image(systemName: "delete.left")
                .font(.system(size: 22, weight: .medium))
                .foregroundColor(palette.textPrimary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    Circle()
                        .fill(palette.buttonDefault)
                )
        }
        .buttonStyle(PlainButtonStyle())
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.5).onEnded { _ in
                viewModel.longPressBackspaceClear()
            }
        )
        .accessibilityIdentifier("btn_backspace")
    }

    private var equalsButton: some View {
        Button(action: {
            viewModel.equalsButton()
        }) {
            Text("=")
        }
        .buttonStyle(CalcButtonStyle(backgroundColor: palette.buttonEquals, textColor: palette.textPrimary, isCircle: true, isCompact: false))
        .accessibilityIdentifier("btn_equals")
    }
}
