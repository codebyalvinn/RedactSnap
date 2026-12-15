import CoreImage

/// Gaussian blur pada kotak-kotak sensitif.
enum BlurRenderer {
    static let minimumRadius = 14.0
    /// Radius mengikuti tinggi kotak: radius tetap membuat teks besar masih terbaca.
    static let radiusPerHeight = 0.4
    static let padding: CGFloat = 5

    static func radius(for rect: CGRect) -> Double {
        max(minimumRadius, Double(rect.height) * radiusPerHeight)
    }

    /// `rects`: piksel `CGImage` (origin kiri-atas). `nil` bila render gagal.
    /// `padding`: kotak sensor OCR diperluas 5 px; kotak gambar pengguna (editor) memakai 0.
    static func render(_ image: CGImage, redacting rects: [CGRect], padding: CGFloat = padding) -> CGImage? {
        let base = CIImage(cgImage: image)
        let extent = base.extent
        // Clamp dulu agar tepi tidak memudar transparan, baru dipotong per kotak.
        let clamped = base.clampedToExtent()

        var output = base
        for rect in rects {
            // Core Image memakai origin kiri-bawah.
            let flipped = CGRect(x: rect.minX, y: extent.height - rect.maxY, width: rect.width, height: rect.height)
            let target = flipped.insetBy(dx: -padding, dy: -padding).integral.intersection(extent)
            guard !target.isEmpty else { continue }
            let blurred = clamped.applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: radius(for: rect)])
            output = blurred.cropped(to: target).composited(over: output)
        }

        let context = CIContext(options: [.cacheIntermediates: false])
        defer { context.clearCaches() }
        let colorSpace = image.colorSpace ?? CGColorSpaceCreateDeviceRGB()
        return context.createCGImage(output, from: extent, format: .BGRA8, colorSpace: colorSpace)
    }

    /// Blur hanya di area putih pada `mask` (abu-abu seukuran gambar). Dipakai pena privasi.
    static func render(_ image: CGImage, blurringWhereMasked mask: CGImage, radius: Double) -> CGImage? {
        let base = CIImage(cgImage: image)
        let extent = base.extent
        let blurred = base.clampedToExtent()
            .applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: radius])
            .cropped(to: extent)
        let output = blurred.applyingFilter("CIBlendWithMask", parameters: [
            kCIInputBackgroundImageKey: base,
            kCIInputMaskImageKey: CIImage(cgImage: mask)
        ])
        let context = CIContext(options: [.cacheIntermediates: false])
        defer { context.clearCaches() }
        let colorSpace = image.colorSpace ?? CGColorSpaceCreateDeviceRGB()
        return context.createCGImage(output, from: extent, format: .BGRA8, colorSpace: colorSpace)
    }
}
