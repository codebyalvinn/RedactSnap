import AppKit
import SwiftUI

/// Siklus hidup editor: satu jendela, fokus/aktivasi, menu Edit sementara, Done/Cancel, pelepasan memori.
@MainActor
final class EditorController: NSObject, NSWindowDelegate {
    private let history: SnapHistory
    private var window: EditorWindow?
    private var document: EditorDocument?
    private var previousApp: NSRunningApplication?
    private var isClosing = false

    var isOpen: Bool { window != nil }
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
        show(EditorDocument(source: handoff.original, mode: .live, scale: handoff.scale, regions: handoff.regions,
                            historyEntryID: handoff.historyEntryID, bakedCount: 0))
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
        installEditMenu()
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
        guard let document else { return false }
        let flags = event.modifierFlags.intersection([.command, .option, .control])
        guard flags.isEmpty else { return false }
        switch event.keyCode {
        case 51, 117: // ⌫ / ⌦
            guard document.selection != nil else { return false }
            document.deleteSelection()
            return true
        case 53: // Esc
            if document.isConfirmingDiscard { close() }
            else if document.tool == .crop { document.cancelCrop() }
            else if document.selection != nil { document.selection = nil }
            else if document.tool != .select { document.selectTool(.select) }
            else { requestClose() }
            return true
        case 123, 124, 125, 126: // ← → ↓ ↑ menggeser item terpilih
            guard document.selection != nil, document.tool == .select else { return false }
            let step: CGFloat = event.modifierFlags.contains(.shift) ? 10 : 1
            switch event.keyCode {
            case 123: document.nudgeSelection(dx: -step, dy: 0)
            case 124: document.nudgeSelection(dx: step, dy: 0)
            case 125: document.nudgeSelection(dx: 0, dy: step)
            default: document.nudgeSelection(dx: 0, dy: -step)
            }
            return true
        case 36, 76: // ↩
            if document.isConfirmingDiscard { document.isConfirmingDiscard = false }
            else if document.tool == .crop { document.selectTool(.select) }
            else { finish(closeAfter: true) }
            return true
        default:
            break
        }
        switch event.charactersIgnoringModifiers?.lowercased() {
        case "v": document.selectTool(.select); return true
        case "c": document.selectTool(.crop); return true
        case "b":
            // `⇧B` ganti gaya sensor; `B` alat kotak sensor.
            if event.modifierFlags.contains(.shift) { document.cycleStyle() } else { document.selectTool(.box) }
            return true
        case "r": document.selectTool(.rectangle); return true
        case "a": document.selectTool(.arrow); return true
        case "h": document.selectTool(.highlight); return true
        case "n": document.selectTool(.step); return true
        case "w": document.selectTool(.note); return true
        case "x": document.selectTool(.privacy); return true
        case "i": document.selectTool(.picker); return true
        case "s": document.selectTool(.textBlur); return true
        case "p": document.selectTool(.pen); return true
        case "m": document.selectTool(.marker); return true
        case "t": document.selectTool(.text); return true
        case "1", "2", "3", "4", "5":
            guard let digit = event.charactersIgnoringModifiers.flatMap({ Int($0) }) else { return false }
            document.setColor(digit)
            return true
        default: return false
        }
    }

    private func handleCommandKey(_ event: NSEvent) -> Bool {
        guard let document else { return false }
        let shift = event.modifierFlags.contains(.shift)
        if event.keyCode == 36 || event.keyCode == 76 { finish(closeAfter: true); return true }
        switch event.charactersIgnoringModifiers?.lowercased() {
        case "z": shift ? document.redo() : document.undo(); return true
        case "w": requestClose(); return true
        case "c":
            // Alat Salin Teks: teks terpilih (atau semua); selain itu gambar hasil.
            if shift { document.copyAllText() }          // ⇧⌘C: semua teks yang boleh disalin
            else if document.tool == .text { document.copyText() } else { finish(closeAfter: false) }
            return true
        case "=", "+": document.zoomIn(); return true
        case "-": document.zoomOut(); return true
        case "0": document.zoomToFit(); return true
        case "1": document.zoomToActualSize(); return true
        case "a" where document.tool == .text:
            document.selectAllText()
            return true
        default: return false
        }
    }

    // MARK: Selesai dan tutup

    /// Render final di background → clipboard + riwayat yang sama → (tutup).
    private func finish(closeAfter: Bool) {
        guard let document, !document.isSaving else { return }
        Task { [weak self] in
            guard let output = await document.renderFinal() else {
                document.show(message: "Couldn't render the image", for: 2.5)
                return
            }
            guard PasteboardWriter.write(output.payload) else {
                document.show(message: "Couldn't copy to the clipboard", for: 2.5)
                return
            }
            // Isi riwayat = isi clipboard. Entri asal yang sudah hilang membuat entri baru.
            let saved = self?.history.replace(id: document.historyEntryID, png: output.payload.png,
                                              redactionCount: output.redactionCount)
            if let saved { document.adopt(historyEntryID: saved) }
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

    /// Melepas semuanya: gambar, pratinjau, undo, jendela, menu sementara.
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
        NSApp.mainMenu = nil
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

    // MARK: Menu Edit sementara

    /// App `.accessory` tidak punya menu; tanpa ini ⌘Z/⌘C/⌘V/⌘A tidak sampai ke text field.
    private func installEditMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem()
        appItem.submenu = NSMenu()
        main.addItem(appItem)
        let editItem = NSMenuItem()
        let edit = NSMenu(title: "Edit")
        edit.addItem(NSMenuItem(title: "Undo", action: Selector(("undo:")), keyEquivalent: "z"))
        let redo = NSMenuItem(title: "Redo", action: Selector(("redo:")), keyEquivalent: "z")
        redo.keyEquivalentModifierMask = [.command, .shift]
        edit.addItem(redo)
        edit.addItem(.separator())
        edit.addItem(NSMenuItem(title: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x"))
        edit.addItem(NSMenuItem(title: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c"))
        edit.addItem(NSMenuItem(title: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v"))
        edit.addItem(NSMenuItem(title: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a"))
        editItem.submenu = edit
        main.addItem(editItem)
        NSApp.mainMenu = main
    }
}
