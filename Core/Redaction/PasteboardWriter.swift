import AppKit

/// Menulis gambar ke clipboard sebagai PNG dan TIFF.
enum PasteboardWriter {
    struct Payload: Sendable {
        let png: Data
        let tiff: Data
    }

    /// Ukuran piksel dipertahankan; `scale` menjadi DPI (Retina = 144) agar saat ditempel
    /// tampil seukuran aslinya dan tetap tajam. Aman dipanggil di background.
    /// TIFF dikompresi LZW (lossless): tanpa kompresi ±20 MB per layar penuh tertahan di RAM.
    /// Kedua format dikodekan bersamaan (hemat ±40–100 ms per layar penuh).
    static func encode(_ image: CGImage, scale: CGFloat) -> Payload? {
        let size = NSSize(width: CGFloat(image.width) / scale, height: CGFloat(image.height) / scale)
        var results: [Data?] = [nil, nil]
        results.withUnsafeMutableBufferPointer { buffer in
            let slots = UncheckedSlots(base: buffer)
            DispatchQueue.concurrentPerform(iterations: 2) { index in
                autoreleasepool {
                    let bitmap = NSBitmapImageRep(cgImage: image)
                    bitmap.size = size
                    slots.base[index] = index == 0 ? bitmap.representation(using: .png, properties: [:])
                                                   : bitmap.tiffRepresentation(using: .lzw, factor: 0)
                }
            }
        }
        guard let png = results[0], let tiff = results[1] else { return nil }
        return Payload(png: png, tiff: tiff)
    }

    /// Tiap iterasi hanya menulis ke slotnya sendiri.
    private struct UncheckedSlots: @unchecked Sendable { let base: UnsafeMutableBufferPointer<Data?> }

    /// Dari PNG yang tersimpan (riwayat): ukuran titik mengikuti DPI di dalam PNG.
    static func payload(fromPNG png: Data) -> Payload? {
        guard let bitmap = NSBitmapImageRep(data: png),
              let tiff = bitmap.tiffRepresentation(using: .lzw, factor: 0) else { return nil }
        return Payload(png: png, tiff: tiff)
    }

    @discardableResult
    static func write(_ payload: Payload, to pasteboard: NSPasteboard = .general) -> Bool {
        let item = NSPasteboardItem()
        item.setData(payload.png, forType: .png)
        item.setData(payload.tiff, forType: .tiff)
        pasteboard.clearContents()
        return pasteboard.writeObjects([item])
    }
}
