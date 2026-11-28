import SwiftUI

struct StreamView: View {
    @EnvironmentObject var state: AppState

    private var latestHR: Int {
      Int(state.vitals.last?.hr_bpm ?? 0)
    }
    private var latestRR: Int {
      Int(state.vitals.last?.rr_ms ?? 0)
    }
    private var latestTS: String {
        guard let ts = state.vitals.last?.ts else { return "—" }
        let f = ISO8601DateFormatter()
        return f.string(from: ts)
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("Live Vitals").font(.title2).bold()
            HStack {
                VStack {
                    Text("HR").font(.caption)
                    Text("\(latestHR) bpm").font(.largeTitle).bold()
                }
                Spacer()
                VStack {
                    Text("RR").font(.caption)
                    Text("\(latestRR) ms").font(.largeTitle).bold()
                }
            }
            Text("Last: \(latestTS)").font(.footnote).foregroundStyle(.secondary)
            Text("Events: \(state.vitals.count)").font(.footnote).foregroundStyle(.secondary)
            Spacer()
        }
        .padding()
        .onAppear { state.startStreamingVitals() }
        .onDisappear { state.stopStreamingVitals() }
        .navigationTitle("Stream")
    }
}
