import XCTest
@testable import RedactSnap

final class TextBlurTests: XCTestCase {
    private func word(_ text: String, line: Int, x: CGFloat, y: CGFloat = 10, w: CGFloat = 40) -> OCRWord {
        OCRWord(text: text, rect: CGRect(x: x, y: y, width: w, height: 20), line: line)
    }

    func testSelectedWordsOnOneLineBecomeOneRect() {
        let words = [word("a", line: 0, x: 10), word("b", line: 0, x: 60), word("c", line: 0, x: 110)]
        let rects = TextExtraction.lineRects(words: words, range: 0...1, padding: 2)
        XCTAssertEqual(rects, [CGRect(x: 8, y: 8, width: 94, height: 24)])
    }

    func testWordsOnTwoLinesBecomeTwoRects() {
        let words = [word("a", line: 0, x: 10), word("b", line: 1, x: 10, y: 50)]
        XCTAssertEqual(TextExtraction.lineRects(words: words, range: 0...1, padding: 0).count, 2)
    }

    func testRectsAreShiftedByCropOrigin() {
        let words = [word("a", line: 0, x: 10)]
        let rects = TextExtraction.lineRects(words: words, range: 0...0, origin: CGPoint(x: 100, y: 200), padding: 0)
        XCTAssertEqual(rects, [CGRect(x: 110, y: 210, width: 40, height: 20)])
    }

    func testOutOfRangeSelectionGivesNothing() {
        XCTAssertTrue(TextExtraction.lineRects(words: [word("a", line: 0, x: 0)], range: 0...3).isEmpty)
    }

    func testAddingRedactionsIsOneStateChangeWithGivenStyle() {
        let state = EditorState(imageSize: CGSize(width: 400, height: 300), autoRegions: [])
        let next = state.addingRedactions([CGRect(x: 10, y: 10, width: 50, height: 20), CGRect(x: 10, y: 50, width: 50, height: 20)],
                                          style: .solidBar)
        XCTAssertEqual(next?.redactions.count, 2)
        XCTAssertEqual(next?.redactions.map(\.style), [.solidBar, .solidBar])
    }

    func testAddingRedactionsClampsAndDropsTinyRects() {
        let state = EditorState(imageSize: CGSize(width: 100, height: 100), autoRegions: [])
        let next = state.addingRedactions([CGRect(x: 80, y: 10, width: 60, height: 20), CGRect(x: 0, y: 0, width: 2, height: 2)],
                                          style: .blur)
        XCTAssertEqual(next?.redactions.map(\.rect), [CGRect(x: 80, y: 10, width: 20, height: 20)])
    }

    func testAddingRedactionsFailsAsAWholeAtTheItemLimit() {
        var state = EditorState(imageSize: CGSize(width: 400, height: 300), autoRegions: [])
        for _ in 0..<(EditorLimits.maxItems - 1) {
            state = state.addingRedaction(CGRect(x: 0, y: 0, width: 20, height: 20), style: .blur)!.state
        }
        let rects = [CGRect(x: 0, y: 0, width: 20, height: 20), CGRect(x: 30, y: 0, width: 20, height: 20)]
        XCTAssertNil(state.addingRedactions(rects, style: .blur))
    }

    @MainActor func testStyleIsRememberedAndCycles() throws {
        let key = EditorDocument.styleKey
        let saved = AppDefaults.store.object(forKey: key)
        defer { AppDefaults.store.set(saved, forKey: key) }
        AppDefaults.store.removeObject(forKey: key)
        XCTAssertEqual(EditorDocument.savedStyle, .blur)
        let image = try XCTUnwrap(CGContext(data: nil, width: 20, height: 20, bitsPerComponent: 8, bytesPerRow: 0,
                                            space: CGColorSpaceCreateDeviceRGB(),
                                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)?.makeImage())
        let document = EditorDocument(source: image, mode: .live, scale: 1, regions: [], historyEntryID: nil, bakedCount: 0)
        document.cycleStyle()
        XCTAssertEqual(document.redactStyle, .pixelate)
        document.cycleStyle()
        document.cycleStyle()
        XCTAssertEqual(document.redactStyle, .blur)
        document.setStyle(.solidBar)
        XCTAssertEqual(EditorDocument.savedStyle, .solidBar)
    }

    private func textImage() -> CGImage {
        let width = 900, height = 160
        let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue)!
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: context, flipped: false)
        for (text, x) in [("Hello", 20.0), ("Secret", 300.0), ("World", 620.0)] {
            (text as NSString).draw(at: CGPoint(x: x, y: 50), withAttributes: [.font: NSFont.systemFont(ofSize: 64), .foregroundColor: NSColor.black])
        }
        NSGraphicsContext.restoreGraphicsState()
        return context.makeImage()!
    }

    /// OCR nyata: pilih satu kata dengan Sensor Teks, kata itu tidak terbaca lagi dan hanya satu langkah undo.
    @MainActor func testSelectingAWordRedactsItEndToEnd() async throws {
        let document = EditorDocument(source: textImage(), mode: .live, scale: 1, regions: [], historyEntryID: nil, bakedCount: 0)
        document.setStyle(.solidBar)
        document.selectTool(.textBlur)
        for _ in 0..<100 where document.textLoad == .loading || document.textLoad == .idle { try await Task.sleep(nanoseconds: 100_000_000) }
        let target = try XCTUnwrap(document.words.firstIndex { $0.text.lowercased().contains("secret") })
        document.textRange = target...target
        document.blurSelectedWords()
        XCTAssertEqual(document.state.redactions.count, 1)
        XCTAssertEqual(document.state.redactions.first?.style, .solidBar)
        for _ in 0..<100 where document.textLoad == .loading || document.textLoad == .idle { try await Task.sleep(nanoseconds: 100_000_000) }
        XCTAssertFalse(document.words.contains { $0.text.lowercased().contains("secret") }, "kata tersensor tidak terbaca lagi")
        XCTAssertTrue(document.words.contains { $0.text.lowercased().contains("hello") })
        document.undo()
        XCTAssertTrue(document.state.redactions.isEmpty, "satu langkah undo")
    }
}

final class CoveredRectsTests: XCTestCase {
    private func region(_ id: Int, _ rect: CGRect, redacted: Bool) -> AutoRegionState {
        AutoRegionState(id: id, region: DetectedRegion(rect: rect, category: .email, isRedacted: redacted))
    }

    /// Mode live: kotak yang di-toggle off tidak menutupi teks (boleh tersalin); yang aktif menutupinya.
    func testToggledOffRegionIsNotCoveredButActiveOneIs() {
        let state = EditorState(imageSize: CGSize(width: 400, height: 300), autoRegions: [
            region(0, CGRect(x: 10, y: 10, width: 100, height: 20), redacted: true),
            region(1, CGRect(x: 10, y: 100, width: 100, height: 20), redacted: false)])
        let covered = state.coveredRectsRelativeToCrop()
        XCTAssertEqual(covered.count, 1)
        XCTAssertTrue(covered[0].contains(CGPoint(x: 50, y: 20)))
    }

    func testCoveredRectsAreRelativeToCropAndIncludeManualAndPrivacy() {
        var state = EditorState(imageSize: CGSize(width: 400, height: 300))
        state = state.addingRedaction(CGRect(x: 100, y: 100, width: 50, height: 20), style: .blur)!.state
        state = state.addingPrivacyStroke([CGPoint(x: 200, y: 200), CGPoint(x: 260, y: 200)], width: 30)!.state
        state.cropRect = CGRect(x: 50, y: 50, width: 300, height: 200)
        let covered = state.coveredRectsRelativeToCrop()
        XCTAssertTrue(covered.contains(CGRect(x: 50, y: 50, width: 50, height: 20)))
        XCTAssertEqual(covered.count, 1 + state.privacyStrokes[0].coverRects.count)
    }
}

final class PixelSamplerTests: XCTestCase {
    /// 4×3 piksel: baris atas merah, tengah hijau, bawah biru; kolom kanan putih.
    private func image() -> CGImage {
        let colors: [[(UInt8, UInt8, UInt8)]] = [
            [(255, 0, 0), (255, 0, 0), (255, 0, 0), (255, 255, 255)],
            [(0, 255, 0), (0, 255, 0), (0, 255, 0), (255, 255, 255)],
            [(0, 0, 255), (0, 0, 255), (0, 0, 255), (255, 255, 255)]]
        var data = [UInt8]()
        for row in colors { for c in row { data += [c.0, c.1, c.2, 255] } }
        let provider = CGDataProvider(data: Data(data) as CFData)!
        return CGImage(width: 4, height: 3, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: 16,
                       space: CGColorSpace(name: CGColorSpace.sRGB)!,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                       provider: CGDataProvider(data: Data(data) as CFData) ?? provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)!
    }

    func testSamplesExactPixelsWithTopLeftOrigin() {
        let image = image()
        XCTAssertEqual(PixelSampler.sample(image, x: 0, y: 0), RGB8(r: 255, g: 0, b: 0))
        XCTAssertEqual(PixelSampler.sample(image, x: 2, y: 1), RGB8(r: 0, g: 255, b: 0))
        XCTAssertEqual(PixelSampler.sample(image, x: 1, y: 2), RGB8(r: 0, g: 0, b: 255))
        XCTAssertEqual(PixelSampler.sample(image, x: 3, y: 2), RGB8(r: 255, g: 255, b: 255))
    }

    func testOutsideTheImageIsNil() {
        XCTAssertNil(PixelSampler.sample(image(), x: -1, y: 0))
        XCTAssertNil(PixelSampler.sample(image(), x: 4, y: 0))
        XCTAssertNil(PixelSampler.sample(image(), x: 0, y: 3))
    }

    func testGridIsTopDownAndMarksOutsidePixelsNil() {
        let grid = PixelSampler.grid(in: image(), x: 0, y: 0, radius: 1)
        XCTAssertEqual(grid.count, 9)
        XCTAssertNil(grid[0])                                       // kiri-atas di luar gambar
        XCTAssertEqual(grid[4], RGB8(r: 255, g: 0, b: 0))          // tengah = (0,0)
        XCTAssertEqual(grid[7], RGB8(r: 0, g: 255, b: 0))          // satu baris di bawah tengah
    }

    func testFormatting() {
        let color = RGB8(r: 0x3C, g: 0x85, b: 0xE2)
        XCTAssertEqual(color.hex, "#3C85E2")
        XCTAssertEqual(color.rgbText, "rgb(60, 133, 226)")
        XCTAssertEqual(ColorFormat.hex.text(for: color), "#3C85E2")
        XCTAssertEqual(ColorFormat.rgb.text(for: color), "rgb(60, 133, 226)")
    }

    /// Area tersensor memberi warna hasil sensor: Solid Bar #262629 terbaca sebagai itu, bukan warna sumber.
    @MainActor func testPickerReadsTheRedactedRenderNotTheSource() async throws {
        let size = 40
        let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: size, height: size))
        let source = context.makeImage()!
        let document = EditorDocument(source: source, mode: .live, scale: 1, regions: [], historyEntryID: nil, bakedCount: 0)
        document.setStyle(.solidBar)
        document.addRedaction(CGRect(x: 10, y: 10, width: 20, height: 20))
        document.selectTool(.picker)
        for _ in 0..<100 where document.loupe(at: CGPoint(x: 20, y: 20)) == nil { try await Task.sleep(nanoseconds: 50_000_000) }
        XCTAssertEqual(document.hoverColor, RGB8(r: 0x26, g: 0x26, b: 0x29))
        _ = document.loupe(at: CGPoint(x: 2, y: 2))
        XCTAssertEqual(document.hoverColor, RGB8(r: 255, g: 0, b: 0))
        document.copyPickedColor()
        XCTAssertEqual(NSPasteboard.general.string(forType: .string), "#FF0000")
        document.pickerFormat = .rgb
        document.copyPickedColor()
        XCTAssertEqual(NSPasteboard.general.string(forType: .string), "rgb(255, 0, 0)")
        document.pickerFormat = .hex
    }
}

@MainActor final class EditorDocumentZoomTests: XCTestCase {
    private func document(scale: CGFloat = 2) -> EditorDocument {
        let context = CGContext(data: nil, width: 1000, height: 500, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let doc = EditorDocument(source: context.makeImage()!, mode: .live, scale: scale, regions: [], historyEntryID: nil, bakedCount: 0)
        doc.canvasBounds = CGRect(x: 0, y: 0, width: 548, height: 300)
        return doc
    }

    func testPercentIsRelativeToActualSizeAndStepsClampAtFit() {
        let doc = document()
        // Gambar 1000 px, scale 2 → 500 pt asli; tampil 500 pt → 100%.
        XCTAssertEqual(doc.zoomPercent, 100)
        doc.zoomOut()
        XCTAssertEqual(doc.zoom, 1, "tidak bisa lebih kecil dari pas")
        doc.zoomIn()
        XCTAssertEqual(doc.zoomPercent, 125)
    }

    func testZoomIsCappedAt800PercentAndFitResets() {
        let doc = document()
        for _ in 0..<40 { doc.zoomIn() }
        XCTAssertEqual(doc.zoomPercent, 800)
        doc.panBy(CGSize(width: -50, height: 20))
        XCTAssertNotEqual(doc.pan, .zero)
        doc.zoomToFit()
        XCTAssertEqual(doc.zoom, 1)
        XCTAssertEqual(doc.pan, .zero)
    }

    func testActualSizeAndPanOnlyWhenZoomed() {
        let doc = document()
        doc.panBy(CGSize(width: 30, height: 30))
        XCTAssertEqual(doc.pan, .zero, "tidak ada geser saat pas")
        doc.setZoom(3)
        doc.zoomToActualSize()
        XCTAssertEqual(doc.zoomPercent, 100)
    }
}
