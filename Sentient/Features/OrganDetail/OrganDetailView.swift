import SwiftUI

struct OrganDetailView: View {
    @EnvironmentObject var state: AppState
    let organ: Organ
    @State private var item: Insight?
    @State private var error: String?
    @State private var loading = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if let i = item {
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
                }
                if loading { ProgressView() }
            }
            .padding()
        }
        .navigationTitle(organ.rawValue.capitalized)
        .task {
            do {
                loading = true
                defer { loading = false }
                item = try await state.api.explain(
                    baseURL: state.baseURL,
                    token: state.token,
                    organ: organ,
                    personID: state.personID,
                    date: APIDate.todayUTC()
                )
            } catch {
                self.error = error.localizedDescription
            }
        }
        .alert("Error", isPresented: .constant(error != nil)) {
            Button("OK") { error = nil }
        } message: { Text(error ?? "") }
    }
}
