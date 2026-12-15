/// Undo/redo generik berbasis snapshot. Satu langkah per aksi selesai; maksimum 100 langkah.
struct EditHistory<State: Equatable> {
    static var maxSteps: Int { 100 }

    private(set) var present: State
    private let initial: State
    private var undoStack: [State] = []
    private var redoStack: [State] = []

    init(_ initial: State) {
        self.initial = initial
        present = initial
    }

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }
    /// Ada perbedaan dari keadaan awal sesi.
    var hasChanges: Bool { present != initial }

    /// Mengembalikan `false` bila keadaan baru sama dengan sekarang (bukan langkah).
    @discardableResult
    mutating func push(_ new: State) -> Bool {
        guard new != present else { return false }
        undoStack.append(present)
        if undoStack.count > Self.maxSteps { undoStack.removeFirst() }
        present = new
        // Cabang redo lama tidak bisa dipakai lagi.
        redoStack.removeAll()
        return true
    }

    @discardableResult
    mutating func undo() -> Bool {
        guard let previous = undoStack.popLast() else { return false }
        redoStack.append(present)
        present = previous
        return true
    }

    @discardableResult
    mutating func redo() -> Bool {
        guard let next = redoStack.popLast() else { return false }
        undoStack.append(present)
        present = next
        return true
    }
}
