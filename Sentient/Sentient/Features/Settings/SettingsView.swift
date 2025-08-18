import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var state: AppState

    @State private var baseURLText: String = ""
    @State private var tokenText: String = ""
    @State private var personText: String = ""
    @State private var error: String?

    var body: some View {
        Form {
            Section("API") {
                TextField("Base URL (e.g., http://127.0.0.1:8000)", text: $baseURLText)
                    .textInputAutocapitalization(.never)
                    .keyboardType(.URL)
                    .autocorrectionDisabled(true)
                SecureField("Bearer Token", text: $tokenText)
                TextField("Person ID", text: $personText)
            }

            if let error {
                Text(error).foregroundStyle(.red).font(.footnote)
            }

            Button("Save") {
                save()
            }
            .buttonStyle(.borderedProminent)
        }
        .onAppear {
            baseURLText = state.baseURL.absoluteString
            tokenText = state.token
            personText = state.personID
        }
        .navigationTitle("Settings")
    }

    private func save() {
        guard let url = URL(string: baseURLText.trimmingCharacters(in: .whitespacesAndNewlines)),
              url.scheme?.hasPrefix("http") == true
        else {
            error = "Invalid Base URL"
            return
        }
        error = nil
        state.baseURL = url
        state.token = tokenText
        state.personID = personText
        state.stopStreamingVitals()
    }
}
