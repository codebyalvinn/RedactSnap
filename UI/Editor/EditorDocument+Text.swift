import AppKit

/// Salin Teks dan Sensor Teks.
extension EditorDocument {
    /// OCR pada gambar yang sudah tersensor + crop, jadi teks tersensor tidak pernah terbaca.
    func loadWords() {
        guard let source, wordsRevision != revision else { return }
        wordsRevision = revision
        textLoad = .loading
        words = []
        textRange = nil
        wordsTask?.cancel()
        let snapshot = state
        // Sensor Teks perlu semua kata yang terbaca; filter pola sensitif hanya untuk menyalin.
        let mode: EditorSourceMode = tool == .textBlur ? .live : mode
        let currentRevision = revision
        wordsTask = Task {
            let result: [OCRWord]? = await Task.detached(priority: .userInitiated) {
                guard let image = EditorRenderer.render(source, state: snapshot, applyCrop: true) else { return nil }
                guard let found = try? await TextRecognizer.recognizeWords(in: image, timeout: 8) else { return nil }
                let covered = snapshot.coveredRectsRelativeToCrop()
                return TextExtraction.copyable(words: found, redactions: covered, mode: mode)
            }.value
            guard !Task.isCancelled, currentRevision == revision else { return }
            if let result {
                words = result
                textLoad = result.isEmpty ? .empty : .ready
                if pendingCopyAll { pendingCopyAll = false; copyText(all: true) }
            } else {
                textLoad = .failed
                pendingCopyAll = false
            }
        }
    }

    /// Kotak kata dalam piksel gambar sumber.
    func sourceRect(ofWord index: Int) -> CGRect {
        guard words.indices.contains(index) else { return .null }
        return words[index].rect.offsetBy(dx: state.cropRect.minX, dy: state.cropRect.minY)
    }

    /// Menyalin kata terpilih (atau semuanya) sebagai teks biasa. Mengembalikan jumlah kata.
    @discardableResult
    func copyText(all: Bool = false) -> Int {
        let chosen: [OCRWord]
        if !all, let range = textRange, range.upperBound < words.count { chosen = Array(words[range]) } else { chosen = words }
        guard !chosen.isEmpty else { show(message: textLoad == .loading ? "Still reading text…" : "No text to copy"); return 0 }
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(TextExtraction.text(from: chosen), forType: .string)
        show(message: "Copied \(chosen.count) word\(chosen.count == 1 ? "" : "s")")
        return chosen.count
    }

    /// Sensor Teks: menyensor kata terpilih (satu kotak per baris) dengan gaya aktif, satu langkah undo.
    func blurSelectedWords() {
        guard let range = textRange, range.upperBound < words.count else { return }
        let rects = TextExtraction.lineRects(words: words, range: range, origin: state.cropRect.origin)
        let count = range.count
        guard let next = state.addingRedactions(rects, style: redactStyle) else {
            if state.isAtItemLimit || state.itemCount + rects.count > EditorLimits.maxItems { reject() }
            return
        }
        textRange = nil
        commit(next)
        show(message: "Redacted \(count) word\(count == 1 ? "" : "s")")
    }

    /// `⇧⌘C` dari alat mana pun: salin semua teks yang boleh disalin (membaca dulu bila perlu).
    func copyAllText() {
        guard canCopyText else { return show(message: "Text couldn't be read", for: 2) }
        if tool.isTextTool, textLoad == .ready || textLoad == .empty { copyText(all: true); return }
        pendingCopyAll = true
        show(message: "Reading text…")
        if tool.isTextTool { wordsRevision = -1; loadWords() } else { selectTool(.text) }
    }

    func selectAllText() { if !words.isEmpty { textRange = 0...(words.count - 1) } }
}
