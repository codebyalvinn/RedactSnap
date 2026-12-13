import CoreGraphics

/// Konversi seleksi ke parameter ScreenCaptureKit: murni, tanpa UI.
enum CaptureGeometry {
    /// Rect global AppKit (origin kiri-bawah) → rect lokal display (origin kiri-atas, pt),
    /// dibulatkan keluar ke grid piksel agar hasil capture tidak di-resample (buram).
    static func sourceRect(for globalRect: CGRect, screenFrame: CGRect, scale: CGFloat) -> CGRect {
        let localMinX = globalRect.minX - screenFrame.minX
        let localMinY = screenFrame.maxY - globalRect.maxY
        // Toleransi mencegah galat floating point menambah satu piksel.
        let tolerance: CGFloat = 0.001

        let minX = max(floor(localMinX * scale + tolerance), 0)
        let minY = max(floor(localMinY * scale + tolerance), 0)
        let maxX = min(ceil((localMinX + globalRect.width) * scale - tolerance), screenFrame.width * scale)
        let maxY = min(ceil((localMinY + globalRect.height) * scale - tolerance), screenFrame.height * scale)

        return CGRect(x: minX / scale, y: minY / scale, width: (maxX - minX) / scale, height: (maxY - minY) / scale)
    }

    /// Ukuran output dalam piksel untuk `sourceRect`.
    static func pixelSize(of sourceRect: CGRect, scale: CGFloat) -> (width: Int, height: Int) {
        (Int((sourceRect.width * scale).rounded()), Int((sourceRect.height * scale).rounded()))
    }
}
