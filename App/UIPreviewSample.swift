#if DEBUG
import AppKit

/// Tangkapan sintetis berisi teks contoh palsu, dengan kotak temuan di posisi sebenarnya.
enum UIPreviewSample {
    private static let lines: [(label: String, value: String, category: SensitiveCategory?)] = [
        ("Invite ", "jane.doe@example.com", .email),
        ("API key ", "sk-test-4f9a2c7d1b", .apiKey),
        ("Server is online. Meeting notes follow.", "", nil)
    ]
    private static let font = NSFont.systemFont(ofSize: 26)
    private static let size = CGSize(width: 800, height: 420)

    private static func origin(_ row: Int) -> CGPoint { CGPoint(x: 48, y: 60 + CGFloat(row) * 96) }

    static var regions: [DetectedRegion] {
        lines.enumerated().map { row, line in
            let attributes: [NSAttributedString.Key: Any] = [.font: font]
            let label = (line.label as NSString).size(withAttributes: attributes)
            let value = (line.value as NSString).size(withAttributes: attributes)
            let start = origin(row)
            let rect = line.category == nil
                ? CGRect(x: start.x, y: start.y, width: label.width, height: label.height)
                : CGRect(x: start.x + label.width, y: start.y, width: value.width, height: label.height)
            return DetectedRegion(rect: rect.integral, category: line.category, isRedacted: line.category != nil)
        }
    }

    static func textImage() -> CGImage? {
        guard let context = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8,
                                      bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(origin: .zero, size: size))
        context.translateBy(x: 0, y: size.height)
        context.scaleBy(x: 1, y: -1)
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: true)
        for (row, line) in lines.enumerated() {
            ((line.label + line.value) as NSString).draw(at: origin(row), withAttributes: [.font: font, .foregroundColor: NSColor.black])
        }
        return context.makeImage()
    }
}
#endif
