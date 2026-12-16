import Foundation

/// Aksi dari shelf dan flyout ke app.
struct ShelfActions {
    var redactArea: () -> Void = {}
    var recall: () -> Void = {}
    var enterLicense: () -> Void = {}
    var buy: () -> Void = {}
    var showAbout: () -> Void = {}
    var quit: () -> Void = {}
    var edit: (UUID) -> Void = { _ in }
}
