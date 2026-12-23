import SwiftUI

@main
struct LmonMacApp: App {
    @StateObject private var store = MonitorStore()

    var body: some Scene {
        MenuBarExtra {
            PopupView(store: store)
        } label: {
            GaugeLabelView(store: store)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView(store: store)
        }
    }
}
