import AppKit
import os

/// Menampilkan satu overlay per layar dan mengembalikan hasil seleksi.
@MainActor
final class SelectionOverlayController {
    private let logger = Logger(subsystem: "com.redactsnap.app", category: "capture")
    private var windows: [SelectionOverlayWindow] = []
    private var previousApp: NSRunningApplication?
    private var observers: [NSObjectProtocol] = []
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

        // Aktivasi bersifat asinkron, dan kursor hanya bisa diganti oleh app yang sudah aktif:
        // pasang lagi begitu aktif, agar crosshair muncul sebelum mouse digerakkan.
        observe(NSApplication.didBecomeActiveNotification) { $0.applyCrosshair() }
        observe(NSApplication.didChangeScreenParametersNotification) { $0.finish(nil) }

        NSApp.activate(ignoringOtherApps: true)
        target.makeKeyAndOrderFront(nil)
        target.makeFirstResponder(target.contentView)
        applyCrosshair()

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self, self.isActive else { return }
            self.applyCrosshair()
            self.logger.notice("overlay app active: \(NSApp.isActive, privacy: .public)")
        }
    }

    private func applyCrosshair() {
        NSCursor.crosshair.set()
    }

    private func observe(_ name: Notification.Name, handler: @escaping @MainActor (SelectionOverlayController) -> Void) {
        let token = NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                handler(self)
            }
        }
        observers.append(token)
    }

    private func finish(_ selection: Selection?) {
        observers.forEach(NotificationCenter.default.removeObserver)
        observers.removeAll()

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
