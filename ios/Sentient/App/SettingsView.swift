import SwiftUI

struct SettingsView: View {
    @AppStorage("personId") private var personId: String = "U001"
    @AppStorage("apiBase") private var apiBase: String = "http://127.0.0.1:8000"
    @AppStorage("apiToken") private var apiToken: String = ""
    @AppStorage("useBLE") private var useBLE: Bool = true
    @AppStorage("useHK") private var useHK: Bool = true
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            Form {
                Section("API Configuration") {
                    TextField("Person ID", text: $personId)
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)
                    
                    TextField("API Base URL", text: $apiBase)
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)
                        .keyboardType(.URL)
                    
                    SecureField("API Token", text: $apiToken)
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)
                }
                
                Section("Data Sources") {
                    Toggle("Use BLE Heart Rate", isOn: $useBLE)
                    Toggle("Use HealthKit", isOn: $useHK)
                }
                
                Section("Info") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Protected Endpoints")
                            .font(.headline)
                        Text("• /v1/ingest - Data ingestion")
                        Text("• /v1/report/pdf - PDF generation")
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

#Preview {
    SettingsView()
}
