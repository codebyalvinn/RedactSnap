import SwiftUI

@main
struct RedactSnapApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    init() {
        ScreenAccessProbe.exitIfRequested()
    }

    var body: some Scene {
        // SwiftUI mewajibkan satu Scene. `Settings` tidak pernah membuka jendela sendiri,
        // dan item menunya dibuang karena v1.0 tidak punya Settings window.
        Settings {
            EmptyView()
        }
        .commands {
            CommandGroup(replacing: .appSettings) {}
        }
    }
}
