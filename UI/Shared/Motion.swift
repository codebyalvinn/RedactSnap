import AppKit
import SwiftUI

/// Durasi dan kurva animasi seluruh app. Reduce Motion mematikan gerakan.
enum Motion {
    /// Debug: `RS_SLOW_MOTION=10` memperlambat animasi untuk diperiksa.
    static let timeScale: Double = {
        #if DEBUG
        return ProcessInfo.processInfo.environment["RS_SLOW_MOTION"].flatMap(Double.init) ?? 1
        #else
        return 1
        #endif
    }()

    static var isReduced: Bool {
        NSWorkspace.shared.accessibilityDisplayShouldReduceMotion || AccessibilityOverrides.reduceMotion
    }

    static func duration(_ seconds: TimeInterval) -> TimeInterval { seconds * timeScale }

    static var spring: Animation? {
        isReduced ? nil : .spring(response: 0.34 * timeScale, dampingFraction: 0.7)
    }

    static var fade: Animation { .easeInOut(duration: duration(0.18)) }
}
