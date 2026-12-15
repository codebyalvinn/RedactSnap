import CoreGraphics

/// Komposisi gambar editor: kotak OCR aktif → (H5S2: sensor manual) → crop → (H5S4: anotasi).
/// Satu-satunya jalan keluar gambar dari editor; selalu menerapkan semua sensor aktif.
enum EditorRenderer {
    /// `rectScale`: skala dari piksel sumber ke piksel `image` (pratinjau diperkecil, final = 1).
    /// `nil` bila render gagal; tidak pernah jatuh ke gambar asli.
    static func render(_ image: CGImage, state: EditorState, rectScale: CGFloat = 1, applyCrop: Bool) -> CGImage? {
        autoreleasepool {
            let regions = state.activeRegions()
            var output = image
            if !regions.isEmpty {
                let rects = regions.map { scaled($0.rect, by: rectScale) }
                guard let blurred = BlurRenderer.render(image, redacting: rects) else { return nil }
                output = blurred
            }
            guard applyCrop else { return output }
            let size = CGSize(width: image.width, height: image.height)
            let crop = EditorGeometry.pixelCrop(scaled(state.cropRect, by: rectScale), in: size)
            guard !crop.isEmpty, let cropped = output.cropping(to: crop) else { return nil }
            return cropped
        }
    }

    /// Salinan gambar diperkecil sekali untuk pratinjau. Faktor 1 bila sudah cukup kecil.
    static func previewBase(of source: CGImage, maxSide: Int = EditorLimits.previewMaxSide) -> (image: CGImage, factor: CGFloat)? {
        let longest = max(source.width, source.height)
        guard longest > maxSide else { return (source, 1) }
        let factor = CGFloat(maxSide) / CGFloat(longest)
        let width = max(Int((CGFloat(source.width) * factor).rounded()), 1)
        let height = max(Int((CGFloat(source.height) * factor).rounded()), 1)
        let colorSpace = source.colorSpace ?? CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: colorSpace,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        else { return nil }
        context.interpolationQuality = .high
        context.draw(source, in: CGRect(x: 0, y: 0, width: width, height: height))
        guard let image = context.makeImage() else { return nil }
        return (image, CGFloat(width) / CGFloat(source.width))
    }

    private static func scaled(_ rect: CGRect, by factor: CGFloat) -> CGRect {
        CGRect(x: rect.minX * factor, y: rect.minY * factor, width: rect.width * factor, height: rect.height * factor)
    }
}
