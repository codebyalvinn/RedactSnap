import Foundation

/// Memaksa Reduce Transparency/Motion dan Increase Contrast untuk uji di build Debug, tanpa mengubah System Settings.
enum AccessibilityOverrides {
    static let reduceTransparency = isSet("RS_REDUCE_TRANSPARENCY")
    static let reduceMotion = isSet("RS_REDUCE_MOTION")
    static let increaseContrast = isSet("RS_INCREASE_CONTRAST")

    private static func isSet(_ name: String) -> Bool {
        #if DEBUG
        return ProcessInfo.processInfo.environment[name] != nil
        #else
        return false
        #endif
    }
}
