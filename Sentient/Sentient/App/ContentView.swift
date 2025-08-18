import SwiftUI

struct ContentView: View {
    @ObservedObject var apiClient: APIClient
    @ObservedObject var healthKitReader: HealthKitReader
    @ObservedObject var bleHeartRateClient: BLEHeartRateClient
    @StateObject private var vitalsSSE = VitalsSSE()
    
    @AppStorage("personId") private var personId = "U001"
    @State private var selectedDate = Date()
    @State private var selectedOrgan: Organ?
    @State private var insights: [Organ: Insight] = [:]
    @State private var timelineEntries: [TimelineEntry] = []
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var selectedSystemLayer: SystemLayer = .body
    @State private var showingSettings = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header
                headerView
                
                // Main Content
                HStack(spacing: 0) {
                    // Left Panel - Controls and Timeline
                    VStack(spacing: 16) {
                        controlsView
                        
                        if !timelineEntries.isEmpty {
                            PlaybackView(
                                entries: timelineEntries,
                                selectedDate: selectedDate,
                                onDateSelected: { date in
                                    selectedDate = date
                                    Task {
                                        await loadInsights()
                                    }
                                }
                            )
                        }
                    }
                    .frame(width: 300)
                    .padding()
                    
                    // Center - Body View
                    VStack {
                        SystemsToggle(selectedLayer: $selectedSystemLayer)
                        
                        BodyView(
                            personId: personId,
                            date: selectedDate,
                            insights: insights,
                            selectedOrgan: selectedOrgan,
                            bpmInput: bleHeartRateClient.currentBPM ?? vitalsSSE.bpm,
                            selectedLayer: selectedSystemLayer,
                            onOrganSelected: { organ in
                                selectedOrgan = organ
                            }
                        )
                    }
                    .frame(maxWidth: .infinity)
                    
                    // Right Panel - Insight Panel
                    VStack {
                        if let selectedOrgan = selectedOrgan,
                           let insight = insights[selectedOrgan] {
                            InsightPanel(
                                insight: insight,
                                onExportPDF: {
                                    Task {
                                        await exportPDF()
                                    }
                                }
                            )
                        } else {
                            VStack {
                                Image(systemName: "heart.text.square")
                                    .font(.system(size: 48))
                                    .foregroundColor(.secondary)
                                Text("Select an organ to view insights")
                                    .foregroundColor(.secondary)
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                    .frame(width: 350)
                    .padding()
                }
                
                // Bottom - Micro Coach
                if !insights.isEmpty {
                    MicroCoach(
                        insights: insights,
                        vitals: healthKitReader.currentVitals
                    )
                    .padding()
                }
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
        .onAppear {
            Task {
                await loadInsights()
                await loadTimeline()
            }
            // Connect to vitals SSE
            vitalsSSE.connect(personId: personId, baseURL: apiClient.baseURL)
        }
        .onChange(of: personId) { _ in
            Task {
                await loadInsights()
                await loadTimeline()
            }
        }
        .onChange(of: selectedDate) { _ in
            Task {
                await loadInsights()
            }
        }
        .onChange(of: personId) { newPersonId in
            // Connect to vitals SSE when personId changes
            vitalsSSE.connect(personId: newPersonId, baseURL: apiClient.baseURL)
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
        }
    }
    
    // MARK: - Header View
    
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading) {
                Text("Sentient")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                Text("Health OS")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Online/Offline indicator
            HStack(spacing: 8) {
                Circle()
                    .fill(apiClient.isOnline ? Color.green : Color.red)
                    .frame(width: 8, height: 8)
                Text(apiClient.isOnline ? "Online" : "Offline")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            // Settings button
            Button(action: {
                showingSettings = true
            }) {
                Image(systemName: "gearshape")
                    .font(.title2)
            }
            .buttonStyle(.bordered)
            
            // Export PDF button
            Button("Export PDF") {
                Task {
                    await exportPDF()
                }
            }
            .buttonStyle(.bordered)
        }
        .padding()
        .background(Color(.systemBackground))
        .shadow(radius: 1)
    }
    
    // MARK: - Controls View
    
    private var controlsView: some View {
        VStack(spacing: 16) {
            // Person ID
            VStack(alignment: .leading, spacing: 4) {
                Text("Person ID")
                    .font(.caption)
                    .foregroundColor(.secondary)
                TextField("Person ID", text: $personId)
                    .textFieldStyle(.roundedBorder)
            }
            
            // Date Picker
            VStack(alignment: .leading, spacing: 4) {
                Text("Date")
                    .font(.caption)
                    .foregroundColor(.secondary)
                DatePicker("", selection: $selectedDate, displayedComponents: .date)
                    .datePickerStyle(.compact)
                    .labelsHidden()
            }
            
            // Sync Button
            Button(action: {
                Task {
                    await healthKitReader.syncNow()
                    await loadInsights()
                }
            }) {
                HStack {
                    if isLoading {
                        ProgressView()
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "arrow.clockwise")
                    }
                    Text("Sync Now")
                }
            }
            .buttonStyle(.borderedProminent)
            .disabled(isLoading)
            
            // Last sync info
            if let lastSync = healthKitReader.lastSyncDate {
                Text("Last sync: \(lastSync, style: .relative)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            // Error message
            if let error = errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
            }
        }
        .padding()
        .background(Color(.secondarySystemBackground))
        .cornerRadius(12)
    }
    
    // MARK: - Data Loading
    
    private func loadInsights() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let newInsights: [Organ: Insight]
            
            if apiClient.isOnline {
                newInsights = try await apiClient.insightsAll(
                    personId: personId,
                    date: selectedDate,
                    fallback: true
                )
            } else {
                newInsights = try await apiClient.mockInsightsAll(
                    personId: personId,
                    date: selectedDate
                )
            }
            
            await MainActor.run {
                self.insights = newInsights
                
                // Auto-select worst organ if none selected
                if selectedOrgan == nil {
                    selectedOrgan = findWorstOrgan(in: newInsights)
                }
            }
        } catch {
            await MainActor.run {
                errorMessage = error.localizedDescription
            }
        }
        
        await MainActor.run {
            isLoading = false
        }
    }
    
    private func loadTimeline() async {
        let endDate = selectedDate
        let startDate = Calendar.current.date(byAdding: .day, value: -1, to: endDate) ?? endDate
        
        do {
            let entries: [TimelineEntry]
            
            if apiClient.isOnline {
                entries = try await apiClient.insightsRange(
                    personId: personId,
                    start: startDate,
                    end: endDate,
                    step: "hour"
                )
            } else {
                entries = try await apiClient.mockInsightsRange(
                    personId: personId,
                    start: startDate,
                    end: endDate
                )
            }
            
            await MainActor.run {
                self.timelineEntries = entries
            }
        } catch {
            print("Failed to load timeline: \(error)")
        }
    }
    
    private func exportPDF() async {
        do {
            let pdfData = try await apiClient.reportPDF(
                personId: personId,
                date: selectedDate
            )
            
            await MainActor.run {
                let activityVC = UIActivityViewController(
                    activityItems: [pdfData],
                    applicationActivities: nil
                )
                
                if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                   let window = windowScene.windows.first {
                    window.rootViewController?.present(activityVC, animated: true)
                }
            }
        } catch {
            await MainActor.run {
                errorMessage = "Failed to export PDF: \(error.localizedDescription)"
            }
        }
    }
    
    private func findWorstOrgan(in insights: [Organ: Insight]) -> Organ? {
        var worstOrgan: Organ?
        var worstScore = 100.0
        var worstBandPriority = 0 // 0=green, 1=amber, 2=red
        
        for (organ, insight) in insights {
            guard let score = insight.score,
                  let band = insight.band else { continue }
            
            let bandPriority = band == .red ? 2 : band == .amber ? 1 : 0
            
            if bandPriority > worstBandPriority ||
                (bandPriority == worstBandPriority && score < worstScore) {
                worstOrgan = organ
                worstScore = score
                worstBandPriority = bandPriority
            }
        }
        
        return worstOrgan
    }
}
