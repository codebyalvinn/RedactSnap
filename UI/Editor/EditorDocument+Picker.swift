import AppKit

/// Color picker: sampel dari render tersensor, lup, dan salin warna.
extension EditorDocument {
    /// Sampel diambil dari hasil render tersensor, bukan sumber asli: area tersensor memberi warna hasil sensor.
    func loadSamplingImage() {
        guard let source, samplingRevision != revision else { return }
        samplingRevision = revision
        samplingImage = nil
        samplingTask?.cancel()
        let snapshot = state
        let currentRevision = revision
        samplingTask = Task {
            let image = await Task.detached(priority: .userInitiated) {
                EditorRenderer.render(source, state: snapshot, applyCrop: true, drawsAnnotations: true)
            }.value
            guard !Task.isCancelled, currentRevision == revision, tool == .picker else { return }
            samplingImage = image
            objectWillChange.send()
        }
    }

    /// Hanya menerbitkan perubahan nyata, supaya kanvas tidak menggambar ulang tanpa henti.
    private func setHover(_ color: RGB8?) { if hoverColor != color { hoverColor = color } }

    func dropSamplingImage() {
        samplingTask?.cancel()
        samplingImage = nil
        samplingRevision = -1
        setHover(nil)
    }

    /// Kisi 9×9 di sekitar titik (piksel gambar sumber); memperbarui `hoverColor`. `nil` di luar gambar atau belum siap.
    func loupe(at point: CGPoint?) -> CGImage? {
        guard let image = samplingImage, let point else { setHover(nil); return nil }
        let x = Int((point.x - state.cropRect.minX).rounded(.down)), y = Int((point.y - state.cropRect.minY).rounded(.down))
        guard x >= 0, y >= 0, x < image.width, y < image.height else { setHover(nil); return nil }
        let grid = PixelSampler.grid(in: image, x: x, y: y, radius: 4)
        setHover(grid[4 * 9 + 4])
        return PixelSampler.loupeImage(from: grid, side: 9)
    }

    /// Menyalin warna di bawah kursor sebagai teks (`#RRGGBB` atau `rgb(r, g, b)`).
    func copyPickedColor() {
        guard let color = hoverColor else { show(message: samplingImage == nil ? "Still reading pixels…" : "Move over the image"); return }
        let text = pickerFormat.text(for: color)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        show(message: "Copied \(text) ✓")
    }
}
