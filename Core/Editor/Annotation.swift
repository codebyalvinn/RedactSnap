import Foundation

/// Satu anotasi. Urutan di `EditorState.annotations` = urutan tumpukan (z-order).
struct Annotation: Equatable, Identifiable, Sendable {
    let id: UUID
    var kind: AnnotationKind
    /// Indeks palet 1–5.
    var colorIndex: Int
}
