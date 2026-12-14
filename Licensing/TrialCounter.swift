import Foundation

/// Hitungan redaksi gratis, disimpan lokal.
struct TrialCounter {
    static let limit = 20
    private static let key = "trialRedactionsUsed"

    let defaults: UserDefaults

    var used: Int { max(0, defaults.integer(forKey: Self.key)) }
    var remaining: Int { max(0, Self.limit - used) }

    func consume() {
        defaults.set(min(Self.limit, used + 1), forKey: Self.key)
    }
}
