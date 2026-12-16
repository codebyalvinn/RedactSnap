import AppKit
import os

extension NSPanel {
    /// Potret sebagian isi jendela (area layar `rect`) dengan sudut membulat, untuk Genie.
    func snapshot(ofScreenRect rect: CGRect, cornerRadius: CGFloat) -> CGImage? {
        let start = CACurrentMediaTime()
        defer {
            Logger(subsystem: "com.redactsnap.app", category: "genie")
                .notice("snapshot(cacheDisplay) ms=\(Int((CACurrentMediaTime() - start) * 1000), privacy: .public)")
        }
        guard let view = contentView else { return nil }
        let local = view.convert(convertFromScreen(rect), from: nil)
        guard let bitmap = view.bitmapImageRepForCachingDisplay(in: local) else { return nil }
        view.cacheDisplay(in: local, to: bitmap)
        guard let content = bitmap.cgImage,
              let context = CGContext(data: nil, width: content.width, height: content.height, bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        let full = CGRect(x: 0, y: 0, width: content.width, height: content.height)
        let radius = cornerRadius * CGFloat(content.width) / max(local.width, 1)
        context.addPath(CGPath(roundedRect: full, cornerWidth: radius, cornerHeight: radius, transform: nil))
        context.clip()
        context.draw(content, in: full)
        return context.makeImage()
    }
}
