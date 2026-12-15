import Foundation

/// Item buatan pengguna yang bisa dipilih di alat Select.
enum EditorItemID: Equatable, Hashable, Sendable {
    case redaction(UUID)
    case privacy(UUID)
    case annotation(UUID)
}
