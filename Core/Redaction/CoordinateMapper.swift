import CoreGraphics

/// Box Vision (ternormalisasi, origin kiri-bawah) → piksel `CGImage` (origin kiri-atas).
enum CoordinateMapper {
    static func pixelRect(for box: CGRect, imageWidth: Int, imageHeight: Int) -> CGRect {
        let width = CGFloat(imageWidth)
        let height = CGFloat(imageHeight)
        return CGRect(
            x: box.origin.x * width,
            y: (1 - box.origin.y - box.height) * height,
            width: box.width * width,
            height: box.height * height
        )
    }
}
