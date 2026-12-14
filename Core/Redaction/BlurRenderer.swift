import CoreImage

/// Gaussian blur pada kotak-kotak sensitif.
enum BlurRenderer {
    static let radius = 14.0
    static let padding: CGFloat = 5

    /// `rects`: piksel `CGImage` (origin kiri-atas). `nil` bila render gagal.
    static func render(_ image: CGImage, redacting rects: [CGRect]) -> CGImage? {
        let base = CIImage(cgImage: image)
        let extent = base.extent
        // Clamp dulu agar tepi tidak memudar transparan, baru dipotong per kotak.
        let blurred = base.clampedToExtent().applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: radius])

        var output = base
        for rect in rects {
            // Core Image memakai origin kiri-bawah.
            let flipped = CGRect(x: rect.minX, y: extent.height - rect.maxY, width: rect.width, height: rect.height)
            let target = flipped.insetBy(dx: -padding, dy: -padding).integral.intersection(extent)
            guard !target.isEmpty else { continue }
            output = blurred.cropped(to: target).composited(over: output)
        }

        let context = CIContext(options: [.cacheIntermediates: false])
        defer { context.clearCaches() }
        let colorSpace = image.colorSpace ?? CGColorSpaceCreateDeviceRGB()
        return context.createCGImage(output, from: extent, format: .BGRA8, colorSpace: colorSpace)
    }
}
