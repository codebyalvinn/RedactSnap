import AppKit
import SwiftUI

/// Siklus hidup editor: satu jendela, fokus/aktivasi, Done/Cancel, pelepasan memori.
@MainActor
final class EditorController: NSObject, NSWindowDelegate {
    private let history: SnapHistory
    private var window: EditorWindow?
    private var document: EditorDocument?
    private var previousApp: NSRunningApplication?
    private var isClosing = false

    var hasChanges: Bool { document?.hasChanges ?? false }

    init(history: SnapHistory) {
        self.history = history
        super.init()
    }

    // MARK: Membuka

    /// Dari Quick-HUD: gambar asli diserahkan ke editor.
    func open(live handoff: EditorHandoff) {
        guard acceptsNewDocument() else { return }
        guard EditorLimits.canEdit(pixelWidth: handoff.original.width, pixelHeight: handoff.original.height) else {
            NSSound.beep()
            return
        }
        let document = EditorDocument(source: handoff.original, mode: .live, scale: handoff.scale, regions: handoff.regions,
                            historyEntryID: handoff.historyEntryID, bakedCount: 0,
                            isTextUnreadable: handoff.isTextUnreadable)
        document.sourceApp = handoff.sourceApp
        show(document)
    }

    /// Dari shelf/Recall: hanya hasil tersensor yang dimuat.
    func open(committed id: UUID) {
        guard acceptsNewDocument() else { return }
        guard let png = history.pngData(for: id),
              let source = CGImageSourceCreateWithData(png as CFData, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            NSSound.beep()
            return
        }
        guard EditorLimits.canEdit(pixelWidth: image.width, pixelHeight: image.height) else {
            NSSound.beep()
            return
        }
        let baked = history.entries.first { $0.id == id }?.redactedCount ?? 0
        show(EditorDocument(source: image, mode: .committed, scale: Self.scale(ofPNG: png), regions: [],
                            historyEntryID: id, bakedCount: baked))
    }

    /// Satu editor sekaligus: kosong atau bersih → diganti; ada perubahan → dibawa ke depan dan berkedip.
    func acceptsNewDocument() -> Bool {
        guard window != nil else { return true }
        if let document, document.hasChanges {
            window?.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            document.flash()
            return false
        }
        tearDown(restoreFocus: false)
        return true
    }

    /// Piksel per titik dari DPI di dalam PNG.
    static func scale(ofPNG png: Data) -> CGFloat {
        guard let rep = NSBitmapImageRep(data: png), rep.size.width > 0 else { return 1 }
        return max(CGFloat(rep.pixelsWide) / rep.size.width, 1)
    }

    func seedForPreview() { document?.seedAnnotationsForPreview() }

    #if DEBUG
    /// Pintasan satu huruf, mis. `B`, untuk tangkapan layar tiap alat.
    func pressForPreview(_ key: String) {
        if let command = EditorShortcuts.plain(keyCode: 0xFFFF, characters: key, shift: false) { _ = perform(command) }
    }
    #endif

    private func show(_ document: EditorDocument) {
        self.document = document
        let front = NSWorkspace.shared.frontmostApplication
        previousApp = front?.bundleIdentifier == Bundle.main.bundleIdentifier ? nil : front

        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        let visible = screen?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        let size = EditorGeometry.windowSize(imagePixels: document.imageSize, scale: document.scale,
                                             visibleFrame: visible.size)
        let window = EditorWindow(contentRect: CGRect(origin: .zero, size: size),
                                  styleMask: [.titled, .closable, .resizable, .fullSizeContentView],
                                  backing: .buffered, defer: false)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        window.level = .normal
        window.minSize = EditorGeometry.minWindow
        window.delegate = self
        window.onKey = { [weak self] event in self?.handleKey(event) ?? false }
        window.onCommandKey = { [weak self] event in self?.handleCommandKey(event) ?? false }
        let hosting = NSHostingView(rootView: EditorView(document: document,
                                                         onCancel: { [weak self] in self?.close() },
                                                         onDone: { [weak self] in self?.finish(closeAfter: true) }))
        window.contentView = hosting
        window.setFrame(CGRect(x: visible.midX - size.width / 2, y: visible.midY - size.height / 2,
                               width: size.width, height: size.height), display: false)
        self.window = window
        isClosing = false
        window.alphaValue = Motion.isReduced ? 1 : 0
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        if !Motion.isReduced {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = Motion.duration(0.18)
                window.animator().alphaValue = 1
            }
        }
    }

    // MARK: Keyboard

    private func handleKey(_ event: NSEvent) -> Bool {
        guard event.modifierFlags.intersection([.command, .option, .control]).isEmpty,
              let command = EditorShortcuts.plain(keyCode: event.keyCode, characters: event.charactersIgnoringModifiers,
                                                  shift: event.modifierFlags.contains(.shift)) else { return false }
        return perform(command)
    }

    private func handleCommandKey(_ event: NSEvent) -> Bool {
        guard let command = EditorShortcuts.command(keyCode: event.keyCode, characters: event.charactersIgnoringModifiers,
                                                    shift: event.modifierFlags.contains(.shift)) else { return false }
        return perform(command)
    }

    /// `false` = tidak berlaku di keadaan sekarang; tombol diteruskan ke sistem.
    private func perform(_ command: EditorCommand) -> Bool {
        guard let document else { return false }
        switch command {
        case .tool(let tool): document.selectTool(tool)
        case .color(let index): document.setColor(index)
        case .cycleStyle: document.cycleStyle()
        case .delete:
            guard document.selection != nil else { return false }
            document.deleteSelection()
        case .nudge(let dx, let dy):
            guard document.selection != nil, document.tool == .select else { return false }
            document.nudgeSelection(dx: dx, dy: dy)
        case .escape:
            if document.isConfirmingDiscard { close() }
            else if document.tool == .crop { document.cancelCrop() }
            else if document.selection != nil { document.selection = nil }
            else if document.tool != .select { document.selectTool(.select) }
            else { requestClose() }
        case .confirm:
            if document.isConfirmingDiscard { document.isConfirmingDiscard = false }
            else if document.tool == .crop { document.selectTool(.select) }
            else { finish(closeAfter: true) }
        case .done: finish(closeAfter: true)
        case .close: requestClose()
        case .undo: document.undo()
        case .redo: document.redo()
        case .copy:
            // Alat Salin Teks: teks terpilih (atau semua); selain itu gambar hasil.
            if document.tool == .text { document.copyText() } else { finish(closeAfter: false) }
        case .copyAllText: document.copyAllText()
        case .selectAll:
            guard document.tool == .text else { return false }
            document.selectAllText()
        case .zoomIn: document.zoomIn()
        case .zoomOut: document.zoomOut()
        case .zoomToFit: document.zoomToFit()
        case .zoomToActualSize: document.zoomToActualSize()
        }
        return true
    }

    // MARK: Selesai dan tutup

    /// Render final di background → clipboard + riwayat yang sama → (tutup).
    private func finish(closeAfter: Bool) {
        guard let document, !document.isSaving else { return }
        Task { [weak self] in
            guard let output = await document.renderFinal() else {
                document.show(message: document.canFinish ? "Couldn't render the image" : "Add blur before copying", for: 2.5)
                return
            }
            guard PasteboardWriter.write(output.payload) else {
                document.show(message: "Couldn't copy to the clipboard", for: 2.5)
                return
            }
            // Isi riwayat = isi clipboard. Entri asal yang sudah hilang membuat entri baru.
            let saved = self?.history.replace(id: document.historyEntryID, png: output.payload.png,
                                              redactionCount: output.redactionCount, sourceApp: document.sourceApp)
            if let saved { document.adopt(historyEntryID: saved) }
            if saved == nil, self?.history.retention != .off {
                // Clipboard sudah berisi hasil baru, tetapi riwayat tidak bisa ditulis: beri tahu, baru tutup.
                document.show(message: "Copied, but couldn't save to history", for: 2)
                guard closeAfter else { return }
                let revision = document.revision
                try? await Task.sleep(nanoseconds: 1_600_000_000)
                guard let self, self.document === document, document.revision == revision else { return }
            }
            if closeAfter { self?.close() } else { document.show(message: "Copied ✓") }
        }
    }

    /// Tutup biasa: ada perubahan → strip konfirmasi, selain itu langsung.
    private func requestClose() {
        guard let document else { return }
        if document.hasChanges { document.isConfirmingDiscard = true } else { close() }
    }

    func close() {
        guard window != nil, !isClosing else { return }
        isClosing = true
        guard let window, !Motion.isReduced else { return tearDown(restoreFocus: true) }
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.duration(0.12)
            window.animator().alphaValue = 0
        } completionHandler: { [weak self] in
            MainActor.assumeIsolated { self?.tearDown(restoreFocus: true) }
        }
    }

    /// Melepas semuanya: gambar, pratinjau, undo, jendela.
    private func tearDown(restoreFocus: Bool) {
        guard let window else { return }
        window.delegate = nil
        window.onKey = nil
        window.onCommandKey = nil
        window.orderOut(nil)
        window.contentView = nil
        document?.release()
        document = nil
        self.window = nil
        isClosing = false
        if restoreFocus { reactivatePreviousApp() }
        previousApp = nil
        MemoryRelief.trim()
    }

    private func reactivatePreviousApp() {
        // Bila user sudah pindah ke app lain sendiri, jangan merebut fokus.
        guard let app = previousApp,
              NSWorkspace.shared.frontmostApplication?.bundleIdentifier == Bundle.main.bundleIdentifier else { return }
        if #available(macOS 14, *) { app.activate() } else { app.activate(options: []) }
    }

    func windowShouldClose(_ sender: NSWindow) -> Bool {
        guard let document, document.hasChanges else { return true }
        document.isConfirmingDiscard = true
        return false
    }

    func windowWillClose(_ notification: Notification) {
        tearDown(restoreFocus: true)
    }
}
