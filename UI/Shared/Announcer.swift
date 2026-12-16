import AppKit

/// Pengumuman singkat untuk VoiceOver: perubahan yang terjadi tanpa fokus berpindah.
@MainActor
enum Announcer {
    static func announce(_ text: String) {
        NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested,
                             userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }
}
