import CoreGraphics

/// Seluruh keadaan yang bisa di-undo. Nilai murni: tanpa bitmap, murah disalin.
struct EditorState: Equatable, Sendable {
    /// Piksel gambar sumber.
    var imageSize: CGSize
    /// Piksel sumber; default = seluruh gambar.
    var cropRect: CGRect
    var autoRegions: [AutoRegionState]
    var redactions: [ManualRedaction] = []
    var privacyStrokes: [PrivacyStroke] = []
    var annotations: [Annotation] = []
    var nextStep = 1

    init(imageSize: CGSize, autoRegions: [AutoRegionState] = []) {
        self.imageSize = imageSize
        cropRect = CGRect(origin: .zero, size: imageSize)
        self.autoRegions = autoRegions
    }

    /// Jumlah item buatan pengguna (batas 200 per sesi).
    var itemCount: Int { redactions.count + privacyStrokes.count + annotations.count }

    var isCropped: Bool { cropRect != CGRect(origin: .zero, size: imageSize) }

    /// Kotak sensor yang ikut tercetak di hasil (beririsan dengan area crop).
    func activeRegions() -> [AutoRegionState] {
        autoRegions.filter { $0.isRedacted && $0.rect.intersects(cropRect) }
    }

    /// Semua area yang tersensor, relatif terhadap pojok crop (koordinat gambar yang di-OCR).
    /// Teks di dalamnya tidak boleh tersalin (EDITOR-SPEC §4).
    func coveredRectsRelativeToCrop() -> [CGRect] {
        let origin = cropRect.origin
        func local(_ rect: CGRect) -> CGRect { rect.offsetBy(dx: -origin.x, dy: -origin.y) }
        var covered = activeRegions().map { local($0.rect.insetBy(dx: -BlurRenderer.padding, dy: -BlurRenderer.padding)) }
        covered += redactions.map { local($0.rect) }
        covered += privacyStrokes.flatMap { $0.coverRects.map(local) }
        return covered
    }

    /// Jumlah sensor di hasil akhir: otomatis aktif + manual yang masih terlihat setelah crop.
    var activeRedactionCount: Int {
        activeRegions().count + redactions.filter { $0.rect.intersects(cropRect) }.count
            + privacyStrokes.filter { $0.bounds.intersects(cropRect) }.count
    }
}
