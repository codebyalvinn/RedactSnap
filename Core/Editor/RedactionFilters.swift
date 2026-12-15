import CoreImage

/// Gaya sensor manual selain Blur: Pixelate dan Solid Bar. Koordinat piksel `CGImage`, origin kiri-atas.
enum RedactionFilters {
    static let solidBarRGB: (r: CGFloat, g: CGFloat, b: CGFloat) = (0x26 / 255, 0x26 / 255, 0x29 / 255)

    /// Ukuran blok = min(sisi pendek / 3, 64), minimal 16 px. Blok kecil bisa ditebak ulang.
    static func pixelBlock(for rect: CGRect) -> CGFloat {
        min(max(min(rect.width, rect.height) / 3, 16), 64)
    }

    static func pixelate(_ image: CGImage, rects: [CGRect]) -> CGImage? {
        let base = CIImage(cgImage: image)
        let extent = base.extent
        let clamped = base.clampedToExtent()
        var output = base
        for rect in rects {
            let flipped = CGRect(x: rect.minX, y: extent.height - rect.maxY, width: rect.width, height: rect.height)
            let target = flipped.integral.intersection(extent)
            guard !target.isEmpty else { continue }
            let pixelated = clamped.applyingFilter("CIPixellate", parameters: [
                kCIInputCenterKey: CIVector(x: target.minX, y: target.minY),
                kCIInputScaleKey: pixelBlock(for: rect)
            ])
            output = pixelated.cropped(to: target).composited(over: output)
        }
        let context = CIContext(options: [.cacheIntermediates: false])
        defer { context.clearCaches() }
        let colorSpace = image.colorSpace ?? CGColorSpaceCreateDeviceRGB()
        return context.createCGImage(output, from: extent, format: .BGRA8, colorSpace: colorSpace)
    }

    /// Isi solid 100% opaque, tanpa sudut bulat.
    static func solidBars(_ image: CGImage, rects: [CGRect]) -> CGImage? {
        guard let context = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: image.colorSpace ?? CGColorSpaceCreateDeviceRGB(),
                                      bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        context.setFillColor(CGColor(srgbRed: solidBarRGB.r, green: solidBarRGB.g, blue: solidBarRGB.b, alpha: 1))
        for rect in rects {
            context.fill(CGRect(x: rect.minX, y: CGFloat(image.height) - rect.maxY, width: rect.width, height: rect.height).integral)
        }
        return context.makeImage()
    }

    /// Mask abu-abu seukuran gambar: putih di bawah goresan, hitam di tempat lain.
    static func strokeMask(width: Int, height: Int, strokes: [(points: [CGPoint], width: CGFloat)], scale: CGFloat) -> CGImage? {
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
        else { return nil }
        context.setFillColor(gray: 0, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.setStrokeColor(gray: 1, alpha: 1)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        for stroke in strokes {
            let mapped = stroke.points.map { CGPoint(x: $0.x * scale, y: CGFloat(height) - $0.y * scale) }
            context.setLineWidth(stroke.width * scale)
            context.addPath(StrokePath.path(mapped))
            context.strokePath()
        }
        return context.makeImage()
    }
}
