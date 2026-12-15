import CoreGraphics
import SwiftUI

/// Distorsi "layar gulir melengkung" pada kartu shelf: semakin jauh dari tengah jendela, kartu makin
/// miring (perspektif silinder), mengecil, kabur, dan memudar. Murni, tanpa UI.
struct ShelfCurve: Equatable {
    /// Posisi kartu relatif terhadap tengah jendela: 0 di tengah, ±1 di tepi, lebih besar di luar.
    let position: CGFloat

    static let maxAngle: CGFloat = 36
    /// Batas putaran absolut supaya kartu di luar jendela tidak berbalik.
    static let limitAngle: CGFloat = 70
    /// Kartu yang masih di dalam zona ini tetap tajam.
    static let sharpZone: CGFloat = 0.5
    static let maxBlur: CGFloat = 14

    init(cardMidX: CGFloat, viewportWidth: CGFloat) {
        let half = max(viewportWidth / 2, 1)
        position = min(max((cardMidX - viewportWidth / 2) / half, -1.5), 1.5)
    }

    private var magnitude: CGFloat { abs(position) }

    /// Derajat putaran sumbu Y: tepi luar kartu menjauh dari penonton. Naik pelan di dekat tengah
    /// agar kartu utama tetap rata, lalu menikung tajam di tepi (seperti silinder).
    var angle: CGFloat {
        // Sisi luar mendekat ke penonton (melebar ke luar), sisi dalam tetap sebagai sumbu.
        let bent = min(pow(min(magnitude, 1.5), 2) * Self.maxAngle, Self.limitAngle)
        return position < 0 ? bent : -bent
    }

    /// Kartu berputar pada sisi yang menghadap tengah, sehingga sisi luarnya mengintip dari tepi jendela.
    var anchor: UnitPoint { position < 0 ? .trailing : .leading }

    /// Tidak mengecil: kartu tepi justru melebar ke luar lewat perspektif.
    var scale: CGFloat { 1 }

    /// Sisi luar kartu (tempat kabur progresif paling kuat): true = sisi kiri.
    var outerIsLeading: Bool { position < 0 }

    /// Kabur naik halus setelah zona tajam, tanpa lonjakan.
    var blur: CGFloat {
        let excess = max(magnitude - Self.sharpZone, 0) / (1 - Self.sharpZone)
        return min(excess * excess, 1.2) * Self.maxBlur
    }

    var opacity: CGFloat { max(1 - max(magnitude - 1.0, 0) * 0.9, 0.3) }

    var saturation: CGFloat { 1 - 0.3 * min(magnitude, 1) }

    /// Kartu yang sangat miring tidak lagi menerima hover/aksi.
    var isInteractive: Bool { magnitude < 0.85 }
}
