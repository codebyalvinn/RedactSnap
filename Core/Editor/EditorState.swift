import CoreGraphics

/// Seluruh keadaan yang bisa di-undo. Nilai murni: tanpa bitmap, murah disalin.
struct EditorState: Equatable, Sendable {
    /// Piksel gambar sumber.
    var imageSize: CGSize
    /// Piksel sumber; default = seluruh gambar.
    var cropRect: CGRect
    var autoRegions: [AutoRegionState]
    var redactions: [ManualRedaction] = []
    var annotations: [Annotation] = []
    var nextStep = 1

    init(imageSize: CGSize, autoRegions: [AutoRegionState] = []) {
        self.imageSize = imageSize
        cropRect = CGRect(origin: .zero, size: imageSize)
        self.autoRegions = autoRegions
    }

    var isCropped: Bool { cropRect != CGRect(origin: .zero, size: imageSize) }

    /// Kotak sensor yang ikut tercetak di hasil (beririsan dengan area crop).
    func activeRegions() -> [AutoRegionState] {
        autoRegions.filter { $0.isRedacted && $0.rect.intersects(cropRect) }
    }

    /// Jumlah sensor di hasil akhir: otomatis aktif + manual yang masih terlihat setelah crop.
    var activeRedactionCount: Int {
        activeRegions().count + redactions.filter { $0.rect.intersects(cropRect) }.count
    }
}
