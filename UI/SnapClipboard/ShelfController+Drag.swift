import AppKit

/// Drag dari kartu: shelf mengerut ke ikon menu bar dan kembali bila drop gagal.
extension ShelfController {
    func cardDragBegan(_ id: UUID) {
        isDragging = true
        isCollapsed = false
        dragID = id
        // Seluruh shelf yang di-Genie ke ikon menu bar (arah vertikal, bentuk corong paling mulus).
        if Motion.isReduced {
            dragSnapshot = nil
        } else if snapshotIsFresh, let cached = settledSnapshot {
            dragSnapshot = cached
        } else {
            dragSnapshot = shelf.flatMap { $0.snapshot(ofScreenRect: $0.frame, cornerRadius: MenuPanelBackground.cornerRadius) }
        }
        model.setDragging(id)
    }

    func cardDrag(_ id: UUID, _ phase: DragPhase) {
        switch phase {
        case .began: break
        case .moved(let point):
            guard isDragging, !isCollapsed, let shelf, !shelf.frame.contains(point) else { return }
            collapse(toward: point)
        case .ended(let success):
            isDragging = false
            model.setDragging(nil)
            if success {
                // Ditunda satu putaran: sumber drag masih dipanggil sistem.
                DispatchQueue.main.async { [weak self] in self?.hide(animated: false) }
            } else if isCollapsed {
                dropFailed(at: NSEvent.mouseLocation)
            }
        }
    }

    /// Shelf dan flyout menyingkir supaya tidak menutupi target drop; shelf mengerut ke ikon menu bar.
    private func collapse(toward point: CGPoint) {
        isCollapsed = true
        for panel in [shelf, flyout, guide].compactMap({ $0 }) {
            panel.ignoresMouseEvents = true
            if panel === shelf {
                panel.alphaValue = 0
            } else {
                NSAnimationContext.runAnimationGroup { context in
                    context.duration = Motion.duration(0.12)
                    panel.animator().alphaValue = 0
                }
            }
        }
        if let dragSnapshot, let shelf {
            genie.run(dragSnapshot, source: shelf.frame, target: GenieGeometry.destination(statusItemFrame: anchor()),
                      reversed: false) {}
        }
    }

    /// Drop gagal: shelf keluar lagi dari ikon menu bar lewat Genie terbalik.
    private func dropFailed(at point: CGPoint) {
        let id = dragID
        let restore: () -> Void = { [weak self] in
            guard let self, let shelf = self.shelf else { return }
            self.isCollapsed = false
            if let id { self.model.selectedID = id }
            self.reveal(shelf, crossfade: true)
        }
        if let dragSnapshot, !Motion.isReduced, let shelf {
            onReturnedToIcon?()
            genie.run(dragSnapshot, source: shelf.frame, target: GenieGeometry.destination(statusItemFrame: anchor()),
                      reversed: true, keepsOverlay: true, completion: restore)
        } else {
            restore()
        }
    }
}
