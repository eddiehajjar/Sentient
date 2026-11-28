import SwiftUI

@main
struct SentientApp: App {
    @StateObject var state = AppState()

    var body: some Scene {
        WindowGroup {
            TabView {
                NavigationStack { HealthView() }
                    .tabItem { Label("Health", systemImage: "checkmark.seal") }

                NavigationStack { DashboardView() }
                    .tabItem { Label("Dashboard", systemImage: "rectangle.grid.2x2") }

                NavigationStack { StreamView() }
                    .tabItem { Label("Stream", systemImage: "waveform") }

                NavigationStack { SettingsView() }
                    .tabItem { Label("Settings", systemImage: "gear") }

                NavigationStack { DebugHarness() }
                    .tabItem { Label("Debug", systemImage: "wrench.and.screwdriver") }
                
                NavigationStack { ExportView() }
                    .tabItem { Label("Export", systemImage: "tray.and.arrow.down") }
            }
            .environmentObject(state)
        }
    }
}
