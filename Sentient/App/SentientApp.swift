import SwiftUI

@main
struct SentientApp: App {
    @StateObject private var apiClient = APIClient()
    @StateObject private var healthKitReader: HealthKitReader
    @StateObject private var bleHeartRateClient = BLEHeartRateClient()
    
    @State private var hasRequestedHealthKitPermission = false
    
    init() {
        let apiClient = APIClient()
        self._apiClient = StateObject(wrappedValue: apiClient)
        self._healthKitReader = StateObject(wrappedValue: HealthKitReader(apiClient: apiClient))
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView(
                apiClient: apiClient,
                healthKitReader: healthKitReader,
                bleHeartRateClient: bleHeartRateClient
            )
            .onAppear {
                setupApp()
            }
        }
    }
    
    private func setupApp() {
        // Request HealthKit permission on first launch
        if !hasRequestedHealthKitPermission {
            Task {
                let authorized = await healthKitReader.requestAuthorization()
                if !authorized {
                    // If HealthKit is not available (simulator), generate mock data
                    healthKitReader.generateMockData()
                }
                hasRequestedHealthKitPermission = true
            }
        }
        
        // Start BLE heart rate monitoring (will be no-op on simulator)
        #if targetEnvironment(simulator)
        bleHeartRateClient.startMockHeartRate()
        #else
        bleHeartRateClient.startScanning()
        #endif
    }
}
