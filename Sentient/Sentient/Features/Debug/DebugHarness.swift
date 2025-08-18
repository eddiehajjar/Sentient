import SwiftUI

struct DebugHarness: View {
    @EnvironmentObject var state: AppState
    @State private var lastMessage: String = ""
    @State private var lastActionTime: Date?

    var body: some View {
        NavigationStack {
            List {
                Section("Configuration") {
                    HStack { Text("Base URL").foregroundStyle(.secondary); Spacer(); Text(state.baseURL.absoluteString).font(.footnote).multilineTextAlignment(.trailing) }
                    HStack { Text("Token").foregroundStyle(.secondary); Spacer(); Text(state.token.isEmpty ? "—" : "•••").font(.footnote) }
                    HStack { Text("Person ID").foregroundStyle(.secondary); Spacer(); Text(state.personID).font(.footnote) }
                    HStack { Text("Insights").foregroundStyle(.secondary); Spacer(); Text("\(state.insights.count)").font(.footnote) }
                    HStack { Text("Export Points").foregroundStyle(.secondary); Spacer(); Text("\(state.exportPoints.count)").font(.footnote) }
                    HStack { Text("Vitals (buffer)").foregroundStyle(.secondary); Spacer(); Text("\(state.vitals.count)").font(.footnote) }
                }

                Section("Quick Actions") {
                    Button("Ingest Demo Data") { Task { await ingestDemoTapped() } }
                    Button("Refresh Insights") { Task { await state.refreshInsights(); stamp("✅ Refreshed insights") } }
                    Button("Export Today") { Task { await state.fetchExport(); stamp("✅ Export fetched (\(state.exportPoints.count))") } }
                    Button("Start Streaming") { state.startStreamingVitals(); stamp("▶️ Streaming started") }
                    Button("Stop Streaming") { state.stopStreamingVitals(); stamp("⏹ Streaming stopped") }
                }

                if !lastMessage.isEmpty {
                    Section("Debug Info") {
                        Text(lastMessage).font(.footnote)
                        if let ts = lastActionTime {
                            Text("At: \(ts.formatted(date: .omitted, time: .standard))").font(.footnote).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .navigationTitle("Debug Harness")
        }
    }

    private func stamp(_ msg: String) {
        lastMessage = msg
        lastActionTime = Date()
    }

    private func ingestDemoTapped() async {
        let result = await state.ingestDemo()
        switch result {
        case .success(let accepted):
            await MainActor.run { stamp("✅ Ingested demo data (accepted \(accepted))") }
        case .failure(let err):
            await MainActor.run { stamp("❌ Ingest failed: \(err.localizedDescription)") }
        }
    }
}
