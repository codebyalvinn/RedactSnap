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
        let colorSpace = image.colorSpace ?? CGColorSpaceCreateDeviceRGB()
        guard let canvas = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
                                     space: colorSpace,
                                     bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        else { return nil }
        canvas.draw(image, in: extent)

        // Satu render kecil per kotak. Merangkai semua kotak jadi satu graf Core Image menahan ±16 MB
        // setelah halaman dengan ratusan temuan (docs/PERF-H6.md).
        let context = CIContext(options: [.cacheIntermediates: false])
        defer { context.clearCaches() }
        for rect in rects {
            // Core Image memakai origin kiri-bawah.
            let flipped = CGRect(x: rect.minX, y: extent.height - rect.maxY, width: rect.width, height: rect.height)
            let target = flipped.insetBy(dx: -padding, dy: -padding).integral.intersection(extent)
            guard !target.isEmpty else { continue }
            let rendered: Bool = autoreleasepool {
                let blurred = clamped.applyingFilter("CIGaussianBlur", parameters: [kCIInputRadiusKey: radius(for: rect)])
                guard let patch = context.createCGImage(blurred, from: target, format: .BGRA8, colorSpace: colorSpace) else { return false }
                canvas.draw(patch, in: target)
                return true
            }
            // Satu kotak gagal = seluruh render gagal; tidak pernah mengeluarkan gambar yang setengah tersensor.
            guard rendered else { return nil }
        }
        return canvas.makeImage()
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
