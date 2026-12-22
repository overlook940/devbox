import SwiftUI

@main
struct DevBoxApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            SettingsView(appState: PanelManager.shared.appState)
                .frame(width: 480, height: 420)
        }
    }
}
