import SwiftUI

struct OrganDetailView: View {
    @EnvironmentObject var state: AppState
    let organ: Organ

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let i = state.selectedInsight, i.organ == organ.rawValue {
                    Text(i.why).font(.headline)
                    Text("Action: \(i.action)")
                    Text("Drivers: \(i.drivers.joined(separator: ", "))")
                    Divider()
                    Text("Contributions").font(.headline)
                    ForEach(i.contribs) { c in
                        HStack {
                            Text(c.feature)
                            Spacer()
                            Text(String(format: "%.2f", c.weight))
                        }
                    }
                } else {
                    VStack(spacing: 12) {
                        ProgressView()
                        Text("Loading \(organ.rawValue.capitalized) details…").foregroundStyle(.secondary)
                    }
                }
            }
            .padding()
        }
        .navigationTitle(organ.rawValue.capitalized)
        .task { await state.explain(organ: organ) }
    }
}
