import CoreGraphics

/// Komposisi gambar editor: kotak OCR aktif → sensor manual (Blur, Pixelate, Solid Bar) → pena privasi
/// → crop → anotasi. Satu-satunya jalan keluar gambar dari editor; selalu menerapkan semua sensor aktif.
enum EditorRenderer {
    /// `rectScale`: skala dari piksel sumber ke piksel `image` (pratinjau diperkecil, final = 1).
    /// `drawsAnnotations`: false untuk OCR salin teks (anotasi tidak boleh memengaruhinya) dan untuk
    /// pratinjau (anotasi digambar kanvas sebagai layer). `nil` bila render gagal; tidak pernah jatuh ke gambar asli.
    static func render(_ image: CGImage, state: EditorState, rectScale: CGFloat = 1, applyCrop: Bool,
                       drawsAnnotations: Bool = false) -> CGImage? {
        autoreleasepool {
            var output = image

            // 1. Kotak OCR otomatis (padding 5 px) dan kotak blur manual (tanpa padding).
            let autoRects = state.activeRegions().map { scaled($0.rect, by: rectScale) }
            if !autoRects.isEmpty {
                guard let blurred = BlurRenderer.render(output, redacting: autoRects) else { return nil }
                output = blurred
            }
            let visible = state.redactions.filter { $0.rect.intersects(state.cropRect) }
            let blurRects = visible.filter { $0.style == .blur }.map { scaled($0.rect, by: rectScale) }
            if !blurRects.isEmpty {
                guard let blurred = BlurRenderer.render(output, redacting: blurRects, padding: 0) else { return nil }
                output = blurred
            }
            let pixelRects = visible.filter { $0.style == .pixelate }.map { scaled($0.rect, by: rectScale) }
            if !pixelRects.isEmpty {
                guard let pixelated = RedactionFilters.pixelate(output, rects: pixelRects) else { return nil }
                output = pixelated
            }
            let barRects = visible.filter { $0.style == .solidBar }.map { scaled($0.rect, by: rectScale) }
            if !barRects.isEmpty {
                guard let barred = RedactionFilters.solidBars(output, rects: barRects) else { return nil }
                output = barred
            }

            // 2. Pena privasi: blur di bawah goresan.
            let strokes = state.privacyStrokes.filter { $0.bounds.intersects(state.cropRect) }
            if !strokes.isEmpty {
                guard let mask = RedactionFilters.strokeMask(
                        width: output.width, height: output.height,
                        strokes: strokes.map { ($0.points, $0.width) }, scale: rectScale) else { return nil }
                let widest = strokes.map(\.width).max() ?? 0
                let radius = max(BlurRenderer.minimumRadius * Double(rectScale), Double(widest) * 0.5 * Double(rectScale))
                guard let blurred = BlurRenderer.render(output, blurringWhereMasked: mask, radius: radius) else { return nil }
                output = blurred
            }

            // 3. Crop.
            var origin = CGPoint.zero
            var size = CGSize(width: output.width, height: output.height)
            if applyCrop {
                let crop = EditorGeometry.pixelCrop(scaled(state.cropRect, by: rectScale),
                                                    in: CGSize(width: image.width, height: image.height))
                guard !crop.isEmpty, let cropped = output.cropping(to: crop) else { return nil }
                output = cropped
                origin = CGPoint(x: crop.minX / rectScale, y: crop.minY / rectScale)
                size = CGSize(width: crop.width, height: crop.height)
            }

            // 4. Anotasi.
            guard drawsAnnotations, !state.annotations.isEmpty else { return output }
            guard let context = CGContext(data: nil, width: Int(size.width), height: Int(size.height), bitsPerComponent: 8,
                                          bytesPerRow: 0, space: output.colorSpace ?? CGColorSpaceCreateDeviceRGB(),
                                          bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
            else { return nil }
            context.draw(output, in: CGRect(origin: .zero, size: size))
            AnnotationPainter.draw(state.annotations, in: context, scale: rectScale, offset: origin,
                                   visibleHeight: size.height / rectScale,
                                   shortSide: min(state.imageSize.width, state.imageSize.height))
            return context.makeImage()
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
