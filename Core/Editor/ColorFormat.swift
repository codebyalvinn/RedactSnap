import Foundation

/// Format yang disalin color picker.
enum ColorFormat: String, CaseIterable, Sendable {
    case hex
    case rgb

    func text(for color: RGB8) -> String { self == .hex ? color.hex : color.rgbText }
}
