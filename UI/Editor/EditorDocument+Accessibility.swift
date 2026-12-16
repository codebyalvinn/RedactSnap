/// Teks untuk VoiceOver: isi kanvas dan item terpilih.
extension EditorDocument {
    var canvasDescription: String {
        let areas = state.activeRedactionCount + (mode == .committed ? bakedCount : 0)
        let notes = state.annotations.count
        var text = "Screenshot, \(areas) \(areas == 1 ? "area" : "areas") redacted"
        if notes > 0 { text += ", \(notes) \(notes == 1 ? "annotation" : "annotations")" }
        if let selection { text += ". Selected: \(describe(selection))" }
        return text
    }

    func describe(_ item: EditorItemID) -> String {
        switch item {
        case .privacy: return "Privacy pen stroke"
        case .redaction(let id):
            return "\(state.redactions.first { $0.id == id }?.style.title ?? "Redaction") box"
        case .annotation(let id):
            switch state.annotations.first(where: { $0.id == id })?.kind {
            case .pen?: return "Pen stroke"
            case .marker?: return "Marker stroke"
            case .arrow?: return "Arrow"
            case .rectangle?: return "Rectangle"
            case .highlight?: return "Highlight"
            case nil: return "Item"
            }
        }
    }
}
