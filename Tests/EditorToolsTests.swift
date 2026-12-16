import AppKit
import CoreGraphics
import XCTest
@testable import RedactSnap

final class EditorToolsTests: XCTestCase {
    private func solid(_ gray: CGFloat = 1, width: Int = 200, height: Int = 100) -> CGImage {
        let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(),
                                bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue)!
        context.setFillColor(CGColor(gray: gray, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return context.makeImage()!
    }

    /// Garis vertikal hitam-putih agar blur/pixelate terdeteksi sebagai perubahan piksel.
    private func stripes(width: Int = 200, height: Int = 100) -> CGImage {
        let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue)!
        for x in stride(from: 0, to: width, by: 4) {
            context.setFillColor(CGColor(gray: (x / 4) % 2 == 0 ? 0 : 1, alpha: 1))
            context.fill(CGRect(x: x, y: 0, width: 4, height: height))
        }
        return context.makeImage()!
    }

    private func pixel(_ image: CGImage, _ x: Int, _ y: Int) -> [Int] {
        let context = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.draw(image, in: CGRect(x: -x, y: -(image.height - 1 - y), width: image.width, height: image.height))
        let data = context.data!.assumingMemoryBound(to: UInt8.self)
        return [Int(data[0]), Int(data[1]), Int(data[2])]
    }

    private func state(for image: CGImage) -> EditorState {
        EditorState(imageSize: CGSize(width: image.width, height: image.height))
    }

    // MARK: Sensor manual

    func testSolidBarIsExactBrandInkAndLeavesOutsideAlone() throws {
        let source = stripes()
        let added = try XCTUnwrap(state(for: source).addingRedaction(CGRect(x: 40, y: 20, width: 80, height: 40), style: .solidBar))
        let out = try XCTUnwrap(EditorRenderer.render(source, state: added.state, applyCrop: false))
        XCTAssertEqual(pixel(out, 80, 40), [0x26, 0x26, 0x29])
        XCTAssertEqual(pixel(out, 40, 20), [0x26, 0x26, 0x29])      // tepi dalam, tanpa sudut bulat
        XCTAssertEqual(pixel(out, 10, 10), pixel(source, 10, 10))
        XCTAssertEqual(pixel(out, 160, 90), pixel(source, 160, 90))
    }

    func testBlurAndPixelateChangePixelsInsideOnly() throws {
        for style in [RedactionStyle.blur, .pixelate] {
            let source = stripes()
            let added = try XCTUnwrap(state(for: source).addingRedaction(CGRect(x: 40, y: 20, width: 80, height: 40), style: style))
            let out = try XCTUnwrap(EditorRenderer.render(source, state: added.state, applyCrop: false))
            XCTAssertNotEqual(pixel(out, 82, 41), pixel(source, 82, 41), "\(style) harus mengubah isi kotak")
            XCTAssertEqual(pixel(out, 10, 10), pixel(source, 10, 10), "\(style) tidak boleh mengubah di luar kotak")
            XCTAssertEqual(pixel(out, 150, 80), pixel(source, 150, 80))
        }
    }

    func testManualBlurHasNoPaddingSoJustOutsideIsUntouched() throws {
        let source = stripes()
        let added = try XCTUnwrap(state(for: source).addingRedaction(CGRect(x: 40, y: 20, width: 80, height: 40), style: .blur))
        let out = try XCTUnwrap(EditorRenderer.render(source, state: added.state, applyCrop: false))
        XCTAssertEqual(pixel(out, 36, 40), pixel(source, 36, 40)) // 4 px di luar: auto-region akan memburamkan (padding 5), manual tidak
    }

    func testPixelateBlockSizeIsClamped() {
        XCTAssertEqual(RedactionFilters.pixelBlock(for: CGRect(x: 0, y: 0, width: 30, height: 30)), 16)
        XCTAssertEqual(RedactionFilters.pixelBlock(for: CGRect(x: 0, y: 0, width: 90, height: 300)), 30)
        XCTAssertEqual(RedactionFilters.pixelBlock(for: CGRect(x: 0, y: 0, width: 900, height: 900)), 64)
    }

    func testTinyOrLimitRedactionsAreRejected() {
        let state = EditorState(imageSize: CGSize(width: 100, height: 100))
        XCTAssertNil(state.addingRedaction(CGRect(x: 0, y: 0, width: 5, height: 40), style: .blur))
        var full = state
        for _ in 0..<EditorLimits.maxItems {
            full = full.addingRedaction(CGRect(x: 1, y: 1, width: 10, height: 10), style: .blur)!.state
        }
        XCTAssertTrue(full.isAtItemLimit)
        XCTAssertNil(full.addingRedaction(CGRect(x: 1, y: 1, width: 10, height: 10), style: .blur))
        XCTAssertNil(full.addingPrivacyStroke([CGPoint(x: 1, y: 1)], width: 10))
    }

    // MARK: Pena privasi

    func testPrivacyStrokeBlursUnderStrokeOnly() throws {
        let source = stripes(width: 300, height: 100)
        let points = (0...10).map { CGPoint(x: 60 + CGFloat($0) * 18, y: 50) }
        let added = try XCTUnwrap(state(for: source).addingPrivacyStroke(points, width: 30))
        let out = try XCTUnwrap(EditorRenderer.render(source, state: added.state, applyCrop: false))
        XCTAssertNotEqual(pixel(out, 140, 50), pixel(source, 140, 50), "di bawah goresan harus kabur")
        XCTAssertEqual(pixel(out, 140, 5), pixel(source, 140, 5), "jauh dari goresan tidak berubah")
        XCTAssertEqual(pixel(out, 5, 50), pixel(source, 5, 50))
    }

    func testPrivacyStrokeCountsAsRedactionAndCoversItsPath() throws {
        let points = [CGPoint(x: 10, y: 10), CGPoint(x: 90, y: 10)]
        let added = try XCTUnwrap(EditorState(imageSize: CGSize(width: 100, height: 100)).addingPrivacyStroke(points, width: 20))
        XCTAssertEqual(added.state.activeRedactionCount, 1)
        let stroke = added.state.privacyStrokes[0]
        XCTAssertTrue(stroke.coverRects.contains { $0.contains(CGPoint(x: 50, y: 10)) })
        var cropped = added.state
        cropped.cropRect = CGRect(x: 0, y: 60, width: 100, height: 40)
        XCTAssertEqual(cropped.activeRedactionCount, 0, "goresan di luar crop tidak dihitung")
    }

    // MARK: Pena dan marker

    func testPenDrawsChosenColorAndIsOffsetByCrop() throws {
        let source = solid(1)
        var s = state(for: source)
        s = try XCTUnwrap(s.addingAnnotation(.pen(points: [CGPoint(x: 60, y: 50), CGPoint(x: 140, y: 50)], width: 8), colorIndex: 2)).state
        s.cropRect = CGRect(x: 40, y: 30, width: 120, height: 40)
        let out = try XCTUnwrap(EditorRenderer.render(source, state: s, applyCrop: true, drawsAnnotations: true))
        XCTAssertEqual(out.width, 120); XCTAssertEqual(out.height, 40)
        // (100,50) sumber = (60,20) pada hasil crop.
        XCTAssertEqual(pixel(out, 60, 20), [0x3C, 0x85, 0xE2])
        XCTAssertEqual(pixel(out, 60, 2), [255, 255, 255])
    }

    func testMarkerIsSemiTransparent() throws {
        let source = solid(1)
        let s = try XCTUnwrap(state(for: source).addingAnnotation(.marker(points: [CGPoint(x: 20, y: 50), CGPoint(x: 180, y: 50)], width: 20), colorIndex: 3)).state
        let out = try XCTUnwrap(EditorRenderer.render(source, state: s, applyCrop: false, drawsAnnotations: true))
        let p = pixel(out, 100, 50)
        XCTAssertGreaterThan(p[2], 100, "biru tidak boleh penuh: marker 35% di atas putih")   // kuning murni punya B rendah
        XCTAssertLessThan(p[2], 250)
        XCTAssertGreaterThan(p[0], 240)
    }

    func testAnnotationsAreSkippedWhenNotRequested() throws {
        let source = solid(1)
        let s = try XCTUnwrap(state(for: source).addingAnnotation(.pen(points: [CGPoint(x: 20, y: 50), CGPoint(x: 180, y: 50)], width: 10), colorIndex: 1)).state
        let out = try XCTUnwrap(EditorRenderer.render(source, state: s, applyCrop: false, drawsAnnotations: false))
        XCTAssertEqual(pixel(out, 100, 50), [255, 255, 255])
    }

    // MARK: Pilih, pindah, hapus

    func testHitTestOrderAndTolerance() throws {
        var s = EditorState(imageSize: CGSize(width: 300, height: 200))
        s = try XCTUnwrap(s.addingRedaction(CGRect(x: 50, y: 50, width: 100, height: 60), style: .blur)).state
        let privacy = try XCTUnwrap(s.addingPrivacyStroke([CGPoint(x: 60, y: 80), CGPoint(x: 140, y: 80)], width: 16))
        s = privacy.state
        let pen = try XCTUnwrap(s.addingAnnotation(.pen(points: [CGPoint(x: 100, y: 60), CGPoint(x: 100, y: 100)], width: 4), colorIndex: 1))
        s = pen.state
        XCTAssertEqual(s.hitItem(at: CGPoint(x: 100, y: 80), tolerance: 4), pen.item, "anotasi paling atas")
        XCTAssertEqual(s.hitItem(at: CGPoint(x: 70, y: 80), tolerance: 4), privacy.item)
        if case .redaction = s.hitItem(at: CGPoint(x: 140, y: 105), tolerance: 4) { } else { XCTFail("harus kotak sensor") }
        XCTAssertNil(s.hitItem(at: CGPoint(x: 250, y: 150), tolerance: 4))
    }

    func testMoveClampsInsideImageAndRemoveRecolorRestyle() throws {
        var s = EditorState(imageSize: CGSize(width: 200, height: 100))
        let box = try XCTUnwrap(s.addingRedaction(CGRect(x: 100, y: 40, width: 60, height: 40), style: .blur))
        s = box.state
        let moved = s.moving(box.item, by: CGSize(width: 500, height: 500))
        XCTAssertEqual(moved.redactions[0].rect.maxX, 200)
        XCTAssertEqual(moved.redactions[0].rect.maxY, 100)
        XCTAssertEqual(moved.restyling(box.item, to: .solidBar).redactions[0].style, .solidBar)
        XCTAssertTrue(moved.removing(box.item).redactions.isEmpty)
        let pen = try XCTUnwrap(s.addingAnnotation(.pen(points: [CGPoint(x: 10, y: 10), CGPoint(x: 20, y: 20)], width: 3), colorIndex: 1))
        XCTAssertEqual(pen.state.recoloring(pen.item, to: 4).annotations[0].colorIndex, 4)
        let shifted = pen.state.moving(pen.item, by: CGSize(width: 30, height: 0))
        if case .pen(let points, _) = shifted.annotations[0].kind { XCTAssertEqual(points[0].x, 40) } else { XCTFail() }
    }

    func testResizeRedactionKeepsMinimum() throws {
        var s = EditorState(imageSize: CGSize(width: 200, height: 100))
        let box = try XCTUnwrap(s.addingRedaction(CGRect(x: 20, y: 20, width: 60, height: 40), style: .blur))
        s = box.state
        guard case .redaction(let id) = box.item else { return XCTFail() }
        let r = s.resizingRedaction(id, handle: .right, to: CGPoint(x: 0, y: 0)).redactions[0].rect
        XCTAssertEqual(r.width, EditorLimits.minRedactionSide, accuracy: 0.001)
    }

    // MARK: Goresan

    func testStrokeWidthCanBeChangedForSelectedItem() throws {
        let added = try XCTUnwrap(EditorState(imageSize: CGSize(width: 200, height: 100))
            .addingPrivacyStroke([CGPoint(x: 10, y: 10), CGPoint(x: 90, y: 10)], width: 20))
        XCTAssertEqual(added.state.strokeWidth(of: added.item), 20)
        XCTAssertEqual(added.state.settingStrokeWidth(added.item, to: 50).strokeWidth(of: added.item), 50)
        let pen = try XCTUnwrap(added.state.addingAnnotation(.pen(points: [CGPoint(x: 5, y: 5)], width: 4), colorIndex: 1))
        XCTAssertEqual(pen.state.settingStrokeWidth(pen.item, to: 9).strokeWidth(of: pen.item), 9)
    }

    func testThinningKeepsEndpointsAndDropsClosePoints() {
        let thin = StrokePath.thinned([CGPoint(x: 0, y: 0), CGPoint(x: 0.5, y: 0), CGPoint(x: 10, y: 0), CGPoint(x: 10.2, y: 0)], minimumDistance: 2)
        XCTAssertEqual(thin.first, CGPoint(x: 0, y: 0))
        XCTAssertEqual(thin.last, CGPoint(x: 10.2, y: 0))
        XCTAssertEqual(thin.count, 3)
    }

    func testDefaultSizesFollowImageNotZoom() {
        XCTAssertEqual(EditorLimits.penWidth(shortSide: 220), 4)
        XCTAssertEqual(EditorLimits.penWidth(shortSide: 1500), 10)
        XCTAssertEqual(EditorLimits.privacyWidth(shortSide: 300), 28)
        XCTAssertGreaterThan(EditorLimits.markerWidth(shortSide: 4500), EditorLimits.penWidth(shortSide: 4500))
    }

    // MARK: Salin teks

    private func word(_ text: String, x: CGFloat, y: CGFloat = 10, line: Int = 0) -> OCRWord {
        OCRWord(text: text, rect: CGRect(x: x, y: y, width: 40, height: 12), line: line)
    }

    func testCopyableTextKeepsReadingOrderAndLines() {
        let words = [word("world", x: 50), word("Hello", x: 0), word("Second", x: 0, y: 40, line: 1)]
        XCTAssertEqual(TextExtraction.copyableText(words: words, redactions: [], mode: .live), "Hello world\nSecond")
    }

    func testWordsUnderRedactionAreDroppedIncludingPaddingBoundary() {
        let words = [word("keep", x: 0), word("secret", x: 100), word("edge", x: 200)]
        // Kotak sensor berakhir 2 px sebelum "edge" mulai → beririsan setelah padding 2 px (batas tepat).
        let boxes = [CGRect(x: 95, y: 0, width: 50, height: 40), CGRect(x: 150, y: 0, width: 49, height: 40)]
        let text = TextExtraction.copyableText(words: words, redactions: boxes, mode: .live)
        XCTAssertEqual(text, "keep")
        // Jarak lebih dari 2 px: tidak dibuang.
        let far = TextExtraction.copyableText(words: words, redactions: [CGRect(x: 150, y: 0, width: 45, height: 40)], mode: .live)
        XCTAssertEqual(far, "keep secret edge".replacingOccurrences(of: "secret ", with: "secret "))
    }

    func testPartialOverlapIsDropped() {
        let words = [word("abc", x: 0), word("def", x: 60)]
        XCTAssertEqual(TextExtraction.copyableText(words: words, redactions: [CGRect(x: 75, y: 15, width: 10, height: 2)], mode: .live), "abc")
    }

    func testCommittedModeDropsSensitiveLookingTokensButLiveKeepsUnblurred() {
        let words = [word("hello", x: 0), word("jane.doe@example.com", x: 60)]
        XCTAssertEqual(TextExtraction.copyableText(words: words, redactions: [], mode: .committed), "hello")
        XCTAssertEqual(TextExtraction.copyableText(words: words, redactions: [], mode: .live), "hello jane.doe@example.com")
    }

    /// Kartu berspasi: tiap kelompok angka tampak aman sendiri-sendiri.
    func testCommittedModeDropsPatternsSplitAcrossWords() {
        let words = [word("Card", x: 0), word("4111", x: 60), word("1111", x: 120), word("1111", x: 180),
                     word("1111", x: 240), word("ok", x: 300), word("4111", x: 0, y: 40, line: 1)]
        XCTAssertEqual(TextExtraction.copyableText(words: words, redactions: [], mode: .committed), "Card ok\n4111")
        XCTAssertEqual(TextExtraction.copyable(words: words, redactions: [], mode: .live).count, words.count)
    }

    func testIndexAtPointFindsWord() {
        let words = [word("a", x: 0), word("b", x: 60)]
        XCTAssertEqual(TextExtraction.index(at: CGPoint(x: 70, y: 15), in: words), 1)
        XCTAssertNil(TextExtraction.index(at: CGPoint(x: 300, y: 15), in: words))
    }

    // MARK: OCR nyata (salin teks)

    private func textImage(_ words: [(String, CGFloat)]) -> CGImage {
        let width = 900, height = 160
        let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue)!
        context.setFillColor(CGColor(gray: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let nsContext = NSGraphicsContext(cgContext: context, flipped: false)
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = nsContext
        for (text, x) in words {
            (text as NSString).draw(at: CGPoint(x: x, y: 50), withAttributes: [.font: NSFont.systemFont(ofSize: 64), .foregroundColor: NSColor.black])
        }
        NSGraphicsContext.restoreGraphicsState()
        return context.makeImage()!
    }

    func testRecognizeWordsAndRedactedTextIsNeverCopied() async throws {
        let image = textImage([("Hello", 20), ("Secret", 330), ("World", 650)])
        let found = try await TextRecognizer.recognizeWords(in: image, timeout: 10)
        let joined = found.map(\.text).joined(separator: " ").lowercased()
        XCTAssertTrue(joined.contains("hello") && joined.contains("secret") && joined.contains("world"), "OCR kata dasar")

        // Sensor Solid Bar di atas "Secret", lalu OCR hasil render: kata itu tidak boleh terbaca.
        var state = EditorState(imageSize: CGSize(width: image.width, height: image.height))
        state = try XCTUnwrap(state.addingRedaction(CGRect(x: 310, y: 20, width: 300, height: 110), style: .solidBar)).state
        let redacted = try XCTUnwrap(EditorRenderer.render(image, state: state, applyCrop: true))
        let after = try await TextRecognizer.recognizeWords(in: redacted, timeout: 10)
        let text = TextExtraction.copyableText(words: after, redactions: [state.redactions[0].rect], mode: .live).lowercased()
        XCTAssertFalse(text.contains("secret"))
        XCTAssertTrue(text.contains("hello"))
    }
}

private extension TextExtraction {
    static func copyableText(words: [OCRWord], redactions: [CGRect], mode: EditorSourceMode) -> String {
        text(from: copyable(words: words, redactions: redactions, mode: mode))
    }
}
