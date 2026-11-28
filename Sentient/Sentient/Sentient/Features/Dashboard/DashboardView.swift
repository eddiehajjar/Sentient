import SwiftUI

struct DashboardView: View {
    @EnvironmentObject var state: AppState

    var body: some View {
        NavigationStack {
            Group {
                if state.insights.isEmpty {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Fetching insights…").foregroundStyle(.secondary)
                    }
                } else {
                    List {
                        ForEach(state.insights) { i in
                            NavigationLink(value: i.organ) {
                                HStack(spacing: 12) {
                                    Circle()
                                        .fill(color(i.band))
                                        .frame(width: 10, height: 10)
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(i.organ.capitalized).font(.headline)
                                        Text(i.why).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing) {
                                        Text("\(i.score)").font(.title3).monospaced().bold()
                                        Text(i.band.capitalized).font(.caption2).foregroundStyle(.secondary)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Dashboard")
            .task { await state.refreshInsights() }
            .refreshable { await state.refreshInsights() }
            .navigationDestination(for: String.self) { organStr in
                OrganDetailView(organ: Organ(rawValue: organStr) ?? .heart)
            }
        }
    }

    private func color(_ band: String) -> Color {
        switch band.lowercased() {
        case "green": return .green
        case "amber", "yellow": return .orange
        case "red": return .red
        default: return .gray
        }
    }
}
