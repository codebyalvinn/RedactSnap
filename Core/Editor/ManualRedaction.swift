import CoreGraphics
import Foundation

/// Kotak sensor buatan pengguna (mulai H5S2). Koordinat dalam piksel gambar sumber.
struct ManualRedaction: Equatable, Identifiable, Sendable {
    let id: UUID
    var rect: CGRect
    var style: RedactionStyle
}
