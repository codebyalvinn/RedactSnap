import AppKit
import SwiftUI

/// Flyout, Guide, dan keyboard.
extension ShelfController {
    // MARK: Flyout dan Guide

    func updateFlyout(immediately: Bool = false) {
        let wanted = menuLogic.isWanted
        let delay = menuLogic.delay
        menuTask?.cancel()
        menuTask = Task { [weak self] in
            if !immediately { try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000)) }
            guard !Task.isCancelled, let self else { return }
            wanted ? self.showFlyout() : self.hideFlyout()
        }
    }

    private func showFlyout() {
        guard let shelf, flyout == nil, !isCollapsed else { return }
        model.setFlyoutOpen(true)
        let panel = MenuPanel()
        panel.onCancel = { [weak self] in self?.hide() }
        let hosting = FirstMouseHostingView(rootView: FlyoutView(model: model))
        panel.contentView = hosting
        let frame = PanelPlacement.sideFrame(size: hosting.fittingSize, beside: shelf.frame,
                                             top: shelf.frame.maxY - 8, visible: visibleArea)
        present(panel, at: frame, slidingFrom: frame.minX >= shelf.frame.maxX ? -8 : 8)
        flyout = panel
    }

    private func hideFlyout() {
        model.setFlyoutOpen(false)
        guideLogic.reset()
        hideGuide()
        guard let panel = flyout else { return }
        flyout = nil
        dismiss(panel)
    }

    func updateGuide(immediately: Bool = false) {
        let wanted = guideLogic.isWanted
        let delay = guideLogic.delay
        guideTask?.cancel()
        guideTask = Task { [weak self] in
            if !immediately { try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000)) }
            guard !Task.isCancelled, let self else { return }
            wanted ? self.showGuide() : self.hideGuide()
        }
    }

    private func showGuide() {
        guard let flyout, guide == nil else { return }
        model.setGuideOpen(true)
        let panel = MenuPanel()
        panel.onCancel = { [weak self] in self?.hide() }
        let hosting = FirstMouseHostingView(rootView: GuideView(onHover: { [weak self] inside in
            // Berada di Guide juga menahan flyout tetap terbuka.
            self?.guideLogic.flyoutHover(inside)
            self?.menuLogic.flyoutHover(inside)
            self?.updateGuide()
            self?.updateFlyout()
        }))
        panel.contentView = hosting
        let frame = PanelPlacement.sideFrame(size: hosting.fittingSize, beside: flyout.frame,
                                             top: flyout.frame.maxY, visible: visibleArea)
        present(panel, at: frame, slidingFrom: frame.minX >= flyout.frame.maxX ? -8 : 8)
        guide = panel
    }

    private func hideGuide() {
        model.setGuideOpen(false)
        guard let panel = guide else { return }
        guide = nil
        dismiss(panel)
    }

    private func present(_ panel: MenuPanel, at frame: CGRect, slidingFrom offset: CGFloat) {
        panel.alphaValue = 0
        panel.setFrame(frame.offsetBy(dx: Motion.isReduced ? 0 : offset, dy: 0), display: false)
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.duration(0.16)
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
            panel.animator().setFrame(frame, display: true)
        } completionHandler: { panel.invalidateShadow() }
    }

    private func dismiss(_ panel: MenuPanel) {
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Motion.duration(0.12)
            panel.animator().alphaValue = 0
        } completionHandler: {
            panel.orderOut(nil)
            panel.contentView = nil
        }
    }

    // MARK: Keyboard

    func handleKey(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
        let chars = event.charactersIgnoringModifiers?.lowercased()
        if flags.contains(.command) {
            if chars == "z" {
                flags.contains(.shift) ? model.redo() : model.undo()
                return true
            }
            if chars == "q" { model.actions.quit(); return true }
            return false
        }
        switch event.keyCode {
        case 123: model.move(.previous)
        case 124: model.move(.next)
        case 125, 126:
            if !model.isFlyoutOpen { menuLogic.click(); updateFlyout(immediately: true) }
            model.moveFlyoutSelection(event.keyCode == 125 ? 1 : -1)
        case 36, 76:
            if model.flyoutSelection != nil { activateFlyoutSelection() }
            else if let id = model.selectedID { model.copy(id) }
        case 51, 117:
            if let id = model.selectedID { withAnimation(Motion.spring) { model.delete(id) } }
        case 14: // E
            guard model.flyoutSelection == nil, let id = model.selectedID else { return false }
            model.edit(id)
        default: return false
        }
        return true
    }

    private func activateFlyoutSelection() {
        guard let index = model.flyoutSelection, model.flyoutItems.indices.contains(index) else { return }
        switch model.flyoutItems[index] {
        case .redact: model.actions.redactArea()
        case .recall: model.actions.recall()
        case .buy: model.actions.buy()
        case .enterLicense: model.actions.enterLicense()
        case .login: model.setOpensAtLogin(!model.opensAtLogin)
        case .clearHistory: withAnimation(Motion.spring) { model.clearHistory() }
        case .guide: guideLogic.click(); updateGuide(immediately: true)
        case .about: model.actions.showAbout()
        case .quit: model.actions.quit()
        }
    }
}
