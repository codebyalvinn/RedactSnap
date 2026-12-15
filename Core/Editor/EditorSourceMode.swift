/// Dari mana editor dibuka. `live` memegang gambar asli (dari Quick-HUD); `committed` hanya
/// memegang hasil yang sudah tersensor (dari shelf/Recall) dan hanya bisa menambah sensor.
enum EditorSourceMode: Equatable, Sendable {
    case live
    case committed
}
