import AppKit

/// Menampilkan satu overlay per layar dan mengembalikan hasil seleksi.
@MainActor
final class SelectionOverlayController {
    private var windows: [SelectionOverlayWindow] = []
    private var previousApp: NSRunningApplication?
    private var screenObserver: NSObjectProtocol?
    private var completion: ((Selection?) -> Void)?

    var isActive: Bool { !windows.isEmpty }

    func begin(completion: @escaping (Selection?) -> Void) {
        guard !isActive else { return }
        self.completion = completion
        previousApp = NSWorkspace.shared.frontmostApplication

        let mouseLocation = NSEvent.mouseLocation
        var keyWindow: SelectionOverlayWindow?

        for screen in NSScreen.screens {
            let window = SelectionOverlayWindow(screen: screen)
            let view = SelectionView(frame: CGRect(origin: .zero, size: screen.frame.size))
            view.onFinish = { [weak self] localRect in
                self?.finish(localRect.map {
                    Selection(rect: SelectionGeometry.globalRect($0, screenFrame: screen.frame), screen: screen)
                })
            }
            window.contentView = view
            window.orderFrontRegardless()
            windows.append(window)
            if screen.frame.contains(mouseLocation) {
                keyWindow = window
            }
        }
        guard let target = keyWindow ?? windows.first else {
            finish(nil)
            return
        }

        // Aktivasi diperlukan agar kursor crosshair dan `Esc` andal.
        NSApp.activate(ignoringOtherApps: true)
        target.makeKeyAndOrderFront(nil)
        target.makeFirstResponder(target.contentView)
        NSCursor.crosshair.set()

        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.finish(nil) }
        }
    }

    private func finish(_ selection: Selection?) {
        if let screenObserver {
            NotificationCenter.default.removeObserver(screenObserver)
        }
        screenObserver = nil

        for window in windows {
            window.orderOut(nil)
            window.contentView = nil
            window.close()
        }
        windows.removeAll()
        NSCursor.arrow.set()

        // Kembalikan fokus ke app sebelumnya agar `⌘V` langsung ke sana.
        previousApp?.activate(options: [])
        previousApp = nil

        let completion = self.completion
        self.completion = nil
        completion?(selection)
    }
}
