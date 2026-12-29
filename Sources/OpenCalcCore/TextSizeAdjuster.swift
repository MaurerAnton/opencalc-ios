// SPDX-License-Identifier: GPL-3.0-only
// TextSizeAdjuster.swift - Dynamic display font sizing ported from OpenCalc

import Foundation

public enum AdjustableTextType: Sendable {
    case input
    case output
}

public enum LayoutOrientation: Sendable {
    case portrait
    case landscape
}

public enum ScreenLayoutSize: Sendable {
    case small
    case normal
    case large
    case xlarge
}

public struct TextSizeBounds: Equatable, Sendable {
    public let minSize: Double
    public let maxSize: Double
}

public enum TextSizeAdjuster {

    public static func bounds(
        orientation: LayoutOrientation,
        screenSize: ScreenLayoutSize,
        textType: AdjustableTextType
    ) -> TextSizeBounds {
        switch textType {
        case .input:
            return inputBounds(orientation: orientation, screenSize: screenSize)
        case .output:
            return outputBounds(orientation: orientation, screenSize: screenSize)
        }
    }

    public static func inputBounds(
        orientation: LayoutOrientation,
        screenSize: ScreenLayoutSize
    ) -> TextSizeBounds {
        switch orientation {
        case .portrait:
            return TextSizeBounds(minSize: 35.0, maxSize: 55.0)
        case .landscape:
            switch screenSize {
            case .large, .xlarge:
                return TextSizeBounds(minSize: 55.0, maxSize: 95.0)
            case .small, .normal:
                return TextSizeBounds(minSize: 35.0, maxSize: 55.0)
            }
        }
    }

    public static func outputBounds(
        orientation: LayoutOrientation,
        screenSize: ScreenLayoutSize
    ) -> TextSizeBounds {
        switch orientation {
        case .portrait:
            return TextSizeBounds(minSize: 25.0, maxSize: 40.0)
        case .landscape:
            switch screenSize {
            case .large, .xlarge:
                return TextSizeBounds(minSize: 25.0, maxSize: 45.0)
            case .small, .normal:
                return TextSizeBounds(minSize: 20.0, maxSize: 30.0)
            }
        }
    }

    public static var defaultPortraitInputSize: Double { 38.0 }
    private static let estimateCharWidthPoints = 20.0

    public static func adjustedFontSize(
        textLength: Int,
        containerWidth: Double,
        bounds: TextSizeBounds
    ) -> Double {
        guard containerWidth > 0 else { return bounds.maxSize }
        // Reduce font size into bounds until estimated width fits
        let maxSize = bounds.maxSize
        let minSize = bounds.minSize
        if Double(textLength) == 0 {
            return maxSize
        }
        var size = maxSize
        while size > minSize {
            let estimatedWidth = Double(textLength) * (size * 0.56)
            if estimatedWidth <= containerWidth {
                return size
            }
            size -= 1.0
        }
        return minSize
    }
}
