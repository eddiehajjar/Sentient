import SwiftUI

struct HealthView: View {
    @EnvironmentObject var state: AppState
    @State private var ok = false
    @State private var status = "Checking…"
    @State private var versionString = ""

    var body: some View {
        VStack(spacing: 14) {
            Circle().fill(ok ? .green : .red).frame(width: 16, height: 16)
            Text(ok ? "Server Online" : "Server Offline").font(.title3).bold()
            if !versionString.isEmpty {
                Text(versionString).font(.footnote).foregroundStyle(.secondary)
            }
            Text(status).font(.footnote).foregroundStyle(.secondary)
            Button("Check Now") { Task { await check() } }
                .buttonStyle(.borderedProminent)
        }
        .padding()
        .task { await check() }
        .navigationTitle("Health")
    }

    @MainActor
    private func check() async {
        do {
            _ = try await state.api.health(baseURL: state.baseURL)
            ok = true
            status = "OK"
            do {
                let v = try await state.api.version(baseURL: state.baseURL, token: state.token)
                if let mv = v["model_version"] as? String {
                    versionString = "Version: \(mv)"
                } else {
                    versionString = ""
                }
            } catch {
                versionString = ""
            }
        } catch {
            ok = false
            status = error.localizedDescription
            versionString = ""
        }
    }
}
