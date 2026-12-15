import XCTest
@testable import RedactSnap

final class SnapPayloadTests: XCTestCase {
    private let png = Data([0x89, 0x50, 0x4E, 0x47, 1, 2, 3])

    func testV2RoundTripKeepsAppNameAndImage() {
        let decoded = SnapPayload.decode(SnapPayload(png: png, sourceApp: "Slack — ünïcode").encoded())
        XCTAssertEqual(decoded.sourceApp, "Slack — ünïcode")
        XCTAssertEqual(decoded.png, png)
    }

    func testNoAppNameDecodesAsNil() {
        XCTAssertNil(SnapPayload.decode(SnapPayload(png: png, sourceApp: nil).encoded()).sourceApp)
    }

    func testV1PlainPNGStillReadable() {
        let decoded = SnapPayload.decode(png)
        XCTAssertEqual(decoded.png, png)
        XCTAssertNil(decoded.sourceApp)
    }

    func testLongNameIsTruncatedOnCharacterBoundary() {
        let name = String(repeating: "é", count: 500)
        let decoded = SnapPayload.decode(SnapPayload(png: png, sourceApp: name).encoded())
        XCTAssertLessThanOrEqual(decoded.sourceApp?.utf8.count ?? 0, SnapPayload.maxNameBytes)
        XCTAssertEqual(decoded.png, png)
    }

    func testCorruptLengthFallsBackSafely() {
        let decoded = SnapPayload.decode(Data([2, 0xFF, 0xFF, 1]))
        XCTAssertNil(decoded.sourceApp)
    }

    @MainActor
    func testHistoryKeepsSourceAppAcrossUpdateAndOldEntriesShowUnknown() async {
        let store = InMemorySnapStore()
        let defaults = UserDefaults(suiteName: "ShelfTests")!
        defaults.removePersistentDomain(forName: "ShelfTests")
        let history = SnapHistory(store: store, defaults: defaults)
        let png = Self.tinyPNG()
        let id = history.add(png: png, redactedCount: 2, sourceApp: "Mail")!
        history.update(id: id, png: png, redactedCount: 1)
        let card = await history.card(for: id)
        XCTAssertEqual(card?.sourceApp, "Mail")
        XCTAssertEqual(card?.pixelSize, CGSize(width: 4, height: 3))
        // Entri v1 (PNG polos) tetap terbaca, nama app "Unknown" ditentukan tampilan (nil).
        let old = SnapEntry(id: UUID(), createdAt: Date(), redactedCount: 0)
        _ = store.save(old, payload: png)
        let oldCard = await history.card(for: old.id)
        XCTAssertNotNil(oldCard)
        XCTAssertNil(oldCard?.sourceApp)
    }

    static func tinyPNG() -> Data {
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 4, pixelsHigh: 3, bitsPerSample: 8,
                                   samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                                   bytesPerRow: 0, bitsPerPixel: 0)!
        return rep.representation(using: .png, properties: [:])!
    }
}

final class ShelfNavigationTests: XCTestCase {
    private let ids = (0..<4).map { _ in UUID() }

    func testMoveStopsAtEndsAndStartsAtFirst() {
        XCTAssertEqual(ShelfNavigation.move(from: nil, in: ids, .next), ids[0])
        XCTAssertEqual(ShelfNavigation.move(from: ids[0], in: ids, .previous), ids[0])
        XCTAssertEqual(ShelfNavigation.move(from: ids[1], in: ids, .next), ids[2])
        XCTAssertEqual(ShelfNavigation.move(from: ids[3], in: ids, .next), ids[3])
        XCTAssertNil(ShelfNavigation.move(from: nil, in: [], .next))
    }

    func testSelectionAfterRemoval() {
        XCTAssertEqual(ShelfNavigation.selection(afterRemoving: ids[1], from: ids), ids[2])
        XCTAssertEqual(ShelfNavigation.selection(afterRemoving: ids[3], from: ids), ids[2])
        XCTAssertNil(ShelfNavigation.selection(afterRemoving: ids[0], from: [ids[0]]))
    }

    func testReconcileDropsMissingSelection() {
        XCTAssertEqual(ShelfNavigation.reconcile(ids[1], with: ids), ids[1])
        XCTAssertNil(ShelfNavigation.reconcile(ids[1], with: [ids[0]]))
    }

    func testVerticalWheelBecomesHorizontalButTrackpadSwipeIsLeftAlone() {
        XCTAssertEqual(ShelfNavigation.horizontalScroll(deltaX: 0, deltaY: -3, precise: false), 30)
        XCTAssertEqual(ShelfNavigation.horizontalScroll(deltaX: 0, deltaY: 12, precise: true), -12)
        XCTAssertNil(ShelfNavigation.horizontalScroll(deltaX: 20, deltaY: 2, precise: true))
    }
}

final class FlyoutLogicTests: XCTestCase {
    func testHoverOpensAndLeavingClosesAfterDelays() {
        var logic = FlyoutLogic()
        XCTAssertFalse(logic.isWanted)
        logic.triggerHover(true)
        XCTAssertTrue(logic.isWanted)
        XCTAssertEqual(logic.delay, FlyoutLogic.openDelay)
        // Pindah dari tombol ke flyout tanpa celah: tetap diinginkan.
        logic.flyoutHover(true)
        logic.triggerHover(false)
        XCTAssertTrue(logic.isWanted)
        logic.flyoutHover(false)
        XCTAssertFalse(logic.isWanted)
        XCTAssertEqual(logic.delay, FlyoutLogic.closeDelay)
    }

    func testClickPinsAndSecondClickReleasesWithoutReopeningWhileHovered() {
        var logic = FlyoutLogic()
        logic.triggerHover(true)
        logic.click()
        logic.triggerHover(false)
        XCTAssertTrue(logic.isWanted, "terkunci")
        logic.triggerHover(true)
        logic.click()
        XCTAssertFalse(logic.isWanted, "dilepas walau kursor masih di tombol")
        logic.triggerHover(false)
        logic.triggerHover(true)
        XCTAssertTrue(logic.isWanted, "hover berikutnya membuka lagi")
    }
}

final class PanelPlacementTests: XCTestCase {
    private let visible = CGRect(x: 0, y: 0, width: 1440, height: 875)

    func testShelfCentresUnderIconAndClampsToScreen() {
        let icon = CGRect(x: 700, y: 875, width: 24, height: 24)
        let frame = PanelPlacement.shelfFrame(size: CGSize(width: 540, height: 212), statusItem: icon, visible: visible)
        XCTAssertEqual(frame.midX, icon.midX, accuracy: 0.5)
        XCTAssertEqual(frame.maxY, 875 - PanelPlacement.gap, accuracy: 0.5)
        let edge = CGRect(x: 1410, y: 875, width: 24, height: 24)
        let clamped = PanelPlacement.shelfFrame(size: CGSize(width: 540, height: 212), statusItem: edge, visible: visible)
        XCTAssertEqual(clamped.maxX, visible.maxX - PanelPlacement.margin, accuracy: 0.5)
    }

    func testSideFramePrefersRightThenFlipsLeft() {
        let size = CGSize(width: 248, height: 300)
        let middle = CGRect(x: 400, y: 600, width: 540, height: 212)
        let right = PanelPlacement.sideFrame(size: size, beside: middle, top: 800, visible: visible)
        XCTAssertEqual(right.minX, middle.maxX + PanelPlacement.gap)
        let nearEdge = CGRect(x: 880, y: 600, width: 540, height: 212)
        let left = PanelPlacement.sideFrame(size: size, beside: nearEdge, top: 800, visible: visible)
        XCTAssertEqual(left.maxX, nearEdge.minX - PanelPlacement.gap)
    }

    func testSideFrameStaysOnScreenVertically() {
        let frame = PanelPlacement.sideFrame(size: CGSize(width: 248, height: 300),
                                             beside: CGRect(x: 100, y: 10, width: 540, height: 212), top: 120, visible: visible)
        XCTAssertGreaterThanOrEqual(frame.minY, visible.minY + PanelPlacement.margin)
    }

    func testNegativeOriginScreen() {
        let left = CGRect(x: -1440, y: 0, width: 1440, height: 875)
        let icon = CGRect(x: -100, y: 875, width: 24, height: 24)
        let frame = PanelPlacement.shelfFrame(size: CGSize(width: 540, height: 212), statusItem: icon, visible: left)
        XCTAssertTrue(left.contains(frame))
    }
}

final class GenieDestinationTests: XCTestCase {
    func testDestinationIsBottomCentreOfStatusItem() {
        let point = GenieGeometry.destination(statusItemFrame: CGRect(x: 1200, y: 875, width: 24, height: 24))
        XCTAssertEqual(point, CGPoint(x: 1212, y: 875))
    }

    func testHUDDestinationIsBottomRightCornerOfVisibleFrame() {
        XCTAssertEqual(GenieGeometry.destination(cornerOf: CGRect(x: 0, y: 25, width: 1440, height: 850)), CGPoint(x: 1440, y: 25))
        // Layar kedua di kiri dengan origin negatif.
        XCTAssertEqual(GenieGeometry.destination(cornerOf: CGRect(x: -1920, y: 0, width: 1920, height: 1055)), CGPoint(x: 0, y: 0))
    }

    func testDestinationOnScreenWithNegativeOrigin() {
        let point = GenieGeometry.destination(statusItemFrame: CGRect(x: -300, y: 900, width: 24, height: 24))
        XCTAssertEqual(point, CGPoint(x: -288, y: 900))
        // Irisan tetap berhingga dan bersambung menuju tujuan di layar kiri.
        let source = CGRect(x: -1000, y: 400, width: 226, height: 150)
        for index in 0..<10 {
            let end = GenieGeometry.slice(index, of: 10, source: source, target: point, progress: 1)
            XCTAssertTrue(end.minX.isFinite && end.minY.isFinite)
        }
    }

    func testDropRectKeepsAspectWithinMaxSide() {
        let wide = GenieGeometry.dropRect(around: CGPoint(x: 500, y: 400), aspect: 226.0 / 150.0)
        XCTAssertEqual(wide.width, 150, accuracy: 0.01)
        XCTAssertEqual(wide.midX, 500, accuracy: 0.01)
        let tall = GenieGeometry.dropRect(around: CGPoint(x: 0, y: 0), aspect: 0.5)
        XCTAssertEqual(tall.height, 150, accuracy: 0.01)
        XCTAssertEqual(tall.width, 75, accuracy: 0.01)
    }

    func testSlicesShareEdgesTowardStatusItem() {
        let source = CGRect(x: 300, y: 300, width: 226, height: 150)
        let target = GenieGeometry.destination(statusItemFrame: CGRect(x: 1200, y: 875, width: 24, height: 24))
        for progress in stride(from: CGFloat(0), through: 1, by: 0.25) {
            let slices = (0..<20).map { GenieGeometry.slice($0, of: 20, source: source, target: target, progress: progress) }
            for pair in zip(slices, slices.dropFirst()) {
                let gap = GenieGeometry.isHorizontalMotion(from: source, to: target)
                    ? abs(pair.0.maxX - pair.1.minX) : abs(pair.0.maxY - pair.1.minY)
                let reverse = GenieGeometry.isHorizontalMotion(from: source, to: target)
                    ? abs(pair.1.maxX - pair.0.minX) : abs(pair.1.maxY - pair.0.minY)
                XCTAssertLessThan(min(gap, reverse), 0.02)
            }
        }
    }
}

@MainActor
final class ShelfModelTests: XCTestCase {
    private final class FakeLogin: LoginItemControlling {
        var isEnabled = false
        var shouldFail = false
        struct Failure: Error {}
        func setEnabled(_ enabled: Bool) throws {
            if shouldFail { throw Failure() }
            isEnabled = enabled
        }
    }

    private func makeModel(login: FakeLogin = FakeLogin()) -> (ShelfModel, SnapHistory) {
        let defaults = UserDefaults(suiteName: "ShelfModelTests")!
        defaults.removePersistentDomain(forName: "ShelfModelTests")
        let history = SnapHistory(store: InMemorySnapStore(), defaults: defaults)
        return (ShelfModel(history: history, isHotKeyAvailable: true, isRecallAvailable: true, loginItem: login), history)
    }

    func testDeleteMovesSelectionToNeighbourAndUndoRestores() {
        let (model, history) = makeModel()
        let png = SnapPayloadTests.tinyPNG()
        let a = history.add(png: png, redactedCount: 1)!
        let b = history.add(png: png, redactedCount: 1)!
        let c = history.add(png: png, redactedCount: 1)!
        XCTAssertEqual(model.ids, [c, b, a])
        model.selectedID = b
        model.delete(b)
        XCTAssertEqual(model.selectedID, a)
        XCTAssertEqual(model.ids, [c, a])
        XCTAssertTrue(model.showUndoToast)
        model.undo()
        XCTAssertEqual(model.ids, [c, b, a])
    }

    func testClearHistoryIsOneUndoStep() {
        let (model, history) = makeModel()
        for _ in 0..<3 { history.add(png: SnapPayloadTests.tinyPNG(), redactedCount: 0) }
        model.clearHistory()
        XCTAssertTrue(model.ids.isEmpty)
        model.undo()
        XCTAssertEqual(model.ids.count, 3)
    }

    func testLoginToggleReflectsSystemStateAndFailureRevertsSwitch() {
        let login = FakeLogin()
        let (model, _) = makeModel(login: login)
        model.setOpensAtLogin(true)
        XCTAssertTrue(model.opensAtLogin)
        login.shouldFail = true
        model.setOpensAtLogin(false)
        XCTAssertTrue(model.opensAtLogin, "gagal: tetap menampilkan keadaan sebenarnya")
        XCTAssertNotNil(model.loginError)
        // User mengubah dari System Settings, lalu flyout dibuka lagi.
        login.shouldFail = false
        login.isEnabled = false
        model.setFlyoutOpen(true)
        XCTAssertFalse(model.opensAtLogin)
    }

    func testFlyoutKeyboardCyclesThroughActionableItems() {
        let (model, _) = makeModel()
        model.isLicensed = false
        model.canBuy = true
        XCTAssertEqual(model.flyoutItems.first, .redact)
        XCTAssertTrue(model.flyoutItems.contains(.buy))
        model.moveFlyoutSelection(1)
        XCTAssertEqual(model.flyoutSelection, 0)
        model.moveFlyoutSelection(-1)
        XCTAssertEqual(model.flyoutSelection, model.flyoutItems.count - 1)
        model.isLicensed = true
        XCTAssertFalse(model.flyoutItems.contains(.enterLicense))
    }

    func testHeaderTitle() {
        let (model, history) = makeModel()
        history.add(png: SnapPayloadTests.tinyPNG(), redactedCount: 1)
        XCTAssertEqual(model.headerTitle, "1 snap · auto-delete 1 h")
        history.retention = .off
        XCTAssertEqual(model.headerTitle, "Snap history is off")
    }

    func testLaunchToastShowsOnlyOncePerDefaultsSuite() {
        let defaults = UserDefaults(suiteName: "ToastTests")!
        defaults.removePersistentDomain(forName: "ToastTests")
        XCTAssertTrue(LaunchToastController.shouldShow(defaults: defaults))
        defaults.set(true, forKey: LaunchToastController.flagKey)
        XCTAssertFalse(LaunchToastController.shouldShow(defaults: defaults))
    }
}
