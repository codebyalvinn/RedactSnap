import AppKit
import SwiftUI

/// Panel tidak pernah aktif, jadi klik pertama harus langsung sampai ke tombol.
final class FirstMouseHostingView<Content: View>: NSHostingView<Content> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
