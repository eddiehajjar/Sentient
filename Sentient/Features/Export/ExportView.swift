import SwiftUI

struct ExportView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        List {
            ForEach(state.exportPoints, id: \.id) { p in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(p.signal_type).font(.headline)
                        Spacer()
                        Text("\(p.value) \(p.unit)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Text(iso(p.timestamp))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
        }
        .navigationTitle("Export")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Reload") { Task { await state.fetchExport() } }
            }
        }
        .task { await state.fetchExport() }
    }

    private func iso(_ date: Date) -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f.string(from: date)
    }
}
