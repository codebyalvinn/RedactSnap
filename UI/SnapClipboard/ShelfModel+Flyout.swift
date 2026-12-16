extension ShelfModel {
    /// Baris yang aktif saat ini (urutan = urutan tampil, tanpa baris status dan menu Auto-delete).
    var flyoutItems: [FlyoutItem] {
        var items: [FlyoutItem] = [.redact, .recall]
        if !isLicensed {
            if canBuy { items.append(.buy) }
            items.append(.enterLicense)
        }
        items += [.login, .clearHistory, .guide, .about, .quit]
        return items
    }

    func moveFlyoutSelection(_ delta: Int) {
        let count = flyoutItems.count
        guard count > 0 else { return }
        guard let current = flyoutSelection else {
            flyoutSelection = delta > 0 ? 0 : count - 1
            return
        }
        flyoutSelection = (current + delta + count) % count
    }
}
