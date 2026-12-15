import Foundation

/// Isi terenkripsi satu entri riwayat. Format v2: `[0x02][panjang nama: 2 byte][nama app UTF-8][PNG]`.
/// Format v1 (tanpa nama app) adalah PNG polos; PNG selalu diawali 0x89, jadi tak pernah ambigu.
/// Nama app sengaja hanya ada di dalam payload terenkripsi, tidak di nama file.
struct SnapPayload: Equatable {
    static let version: UInt8 = 2
    static let maxNameBytes = 200

    let png: Data
    let sourceApp: String?

    func encoded() -> Data {
        let name = Self.truncated(sourceApp ?? "")
        let bytes = Data(name.utf8)
        var data = Data([Self.version, UInt8(bytes.count >> 8), UInt8(bytes.count & 0xFF)])
        data.append(bytes)
        data.append(png)
        return data
    }

    static func decode(_ data: Data) -> SnapPayload {
        guard data.count >= 3, data[data.startIndex] == version else {
            return SnapPayload(png: data, sourceApp: nil)
        }
        let start = data.startIndex
        let length = Int(data[start + 1]) << 8 | Int(data[start + 2])
        guard data.count >= 3 + length else { return SnapPayload(png: data, sourceApp: nil) }
        let name = String(data: data.subdata(in: (start + 3)..<(start + 3 + length)), encoding: .utf8)
        let png = data.subdata(in: (start + 3 + length)..<data.endIndex)
        return SnapPayload(png: png, sourceApp: name.flatMap { $0.isEmpty ? nil : $0 })
    }

    private static func truncated(_ name: String) -> String {
        var result = name
        while result.utf8.count > maxNameBytes { result.removeLast() }
        return result
    }
}
