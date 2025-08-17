import Foundation
import HealthKit
import Combine

class HealthKitReader: NSObject, ObservableObject {
    private let healthStore = HKHealthStore()
    private let apiClient: APIClient
    
    @Published var isAuthorized = false
    @Published var currentVitals = Vitals()
    @Published var lastSyncDate: Date?
    
    private var cancellables = Set<AnyCancellable>()
    private var backgroundDeliveryEnabled = false
    
    // Batch upload settings
    private let batchSize = 50
    private var pendingDataPoints: [DataPoint] = []
    private let batchTimer = Timer.publish(every: 30, on: .main, in: .common).autoconnect()
    
    init(apiClient: APIClient) {
        self.apiClient = apiClient
        super.init()
        
        setupBatchUpload()
        checkAuthorizationStatus()
    }
    
    // MARK: - Authorization
    
    func requestAuthorization() async -> Bool {
        guard HKHealthStore.isHealthDataAvailable() else {
            print("HealthKit is not available on this device")
            return false
        }
        
        let typesToRead: Set<HKObjectType> = [
            HKQuantityType(.restingHeartRate),
            HKQuantityType(.heartRateVariabilitySDNN),
            HKQuantityType(.respiratoryRate),
            HKQuantityType(.bodyTemperature),
            HKCategoryType(.sleepAnalysis)
        ]
        
        do {
            try await healthStore.requestAuthorization(toShare: nil, read: typesToRead)
            await MainActor.run {
                self.isAuthorized = true
            }
            await startDataCollection()
            return true
        } catch {
            print("HealthKit authorization failed: \(error)")
            return false
        }
    }
    
    private func checkAuthorizationStatus() {
        let typesToCheck: Set<HKObjectType> = [
            HKQuantityType(.restingHeartRate),
            HKQuantityType(.heartRateVariabilitySDNN),
            HKQuantityType(.respiratoryRate),
            HKQuantityType(.bodyTemperature)
        ]
        
        for type in typesToCheck {
            let status = healthStore.authorizationStatus(for: type)
            if status == .sharingAuthorized {
                isAuthorized = true
                break
            }
        }
    }
    
    // MARK: - Data Collection
    
    private func startDataCollection() async {
        await setupBackgroundDelivery()
        await startObserving()
        await fetchRecentData()
    }
    
    private func setupBackgroundDelivery() async {
        guard !backgroundDeliveryEnabled else { return }
        
        let typesForBackground: Set<HKObjectType> = [
            HKQuantityType(.restingHeartRate),
            HKQuantityType(.heartRateVariabilitySDNN),
            HKQuantityType(.respiratoryRate),
            HKQuantityType(.bodyTemperature)
        ]
        
        for type in typesForBackground {
            do {
                try await healthStore.enableBackgroundDelivery(for: type, frequency: .immediate)
            } catch {
                print("Failed to enable background delivery for \(type): \(error)")
            }
        }
        
        backgroundDeliveryEnabled = true
    }
    
    private func startObserving() async {
        let typesToObserve: [HKQuantityType] = [
            HKQuantityType(.restingHeartRate),
            HKQuantityType(.heartRateVariabilitySDNN),
            HKQuantityType(.respiratoryRate),
            HKQuantityType(.bodyTemperature)
        ]
        
        for type in typesToObserve {
            await observeQuantityType(type)
        }
    }
    
    private func observeQuantityType(_ type: HKQuantityType) async {
        let query = HKObserverQuery(sampleType: type, predicate: nil) { [weak self] query, completion, error in
            if let error = error {
                print("Observer query error for \(type): \(error)")
                completion()
                return
            }
            
            Task {
                await self?.fetchLatestData(for: type)
                completion()
            }
        }
        
        healthStore.execute(query)
    }
    
    private func fetchRecentData() async {
        let typesToFetch: [HKQuantityType] = [
            HKQuantityType(.restingHeartRate),
            HKQuantityType(.heartRateVariabilitySDNN),
            HKQuantityType(.respiratoryRate),
            HKQuantityType(.bodyTemperature)
        ]
        
        for type in typesToFetch {
            await fetchLatestData(for: type)
        }
    }
    
    private func fetchLatestData(for type: HKQuantityType) async {
        let now = Date()
        let startDate = Calendar.current.date(byAdding: .hour, value: -1, to: now) ?? now
        
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: now, options: .strictStartDate)
        let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
        
        let query = HKSampleQuery(sampleType: type, predicate: predicate, limit: 10, sortDescriptors: [sortDescriptor]) { [weak self] query, samples, error in
            if let error = error {
                print("Sample query error for \(type): \(error)")
                return
            }
            
            guard let samples = samples as? [HKQuantitySample] else { return }
            
            Task {
                await self?.processSamples(samples, for: type)
            }
        }
        
        healthStore.execute(query)
    }
    
    private func processSamples(_ samples: [HKQuantitySample], for type: HKQuantityType) async {
        guard let signalType = type.signalType else { return }
        
        let dataPoints = samples.map { sample in
            DataPoint(
                personId: "U001", // TODO: Make configurable
                timestamp: sample.endDate,
                signalType: signalType,
                value: sample.quantity.doubleValue(for: unitFor(signalType)),
                unit: signalType.unit,
                source: sample.sourceRevision.source.name,
                provenance: "healthkit_ingest",
                notes: nil
            )
        }
        
        await MainActor.run {
            self.pendingDataPoints.append(contentsOf: dataPoints)
            self.updateCurrentVitals(from: samples, type: signalType)
        }
    }
    
    private func unitFor(_ signalType: SignalType) -> HKUnit {
        switch signalType {
        case .heartRate:
            return HKUnit.count().unitDivided(by: HKUnit.minute())
        case .heartRateVariability:
            return HKUnit.secondUnit(with: .milli)
        case .respiratoryRate:
            return HKUnit.count().unitDivided(by: HKUnit.minute())
        case .skinTemperature:
            return HKUnit.degreeCelsius()
        case .sleepEfficiency:
            return HKUnit.percent()
        case .activityLoad:
            return HKUnit.count()
        }
    }
    
    private func updateCurrentVitals(from samples: [HKQuantitySample], type: SignalType) {
        guard let latestSample = samples.first else { return }
        let value = latestSample.quantity.doubleValue(for: unitFor(type))
        
        switch type {
        case .heartRate:
            currentVitals.bpm = value
        case .heartRateVariability:
            currentVitals.hrv = value
        case .respiratoryRate:
            // Not stored in Vitals struct currently
            break
        case .skinTemperature:
            currentVitals.temp = value
        case .sleepEfficiency, .activityLoad:
            // Not stored in Vitals struct currently
            break
        }
    }
    
    // MARK: - Batch Upload
    
    private func setupBatchUpload() {
        batchTimer
            .sink { [weak self] _ in
                Task {
                    await self?.uploadBatch()
                }
            }
            .store(in: &cancellables)
    }
    
    private func uploadBatch() async {
        guard !pendingDataPoints.isEmpty else { return }
        
        let pointsToUpload = Array(pendingDataPoints.prefix(batchSize))
        pendingDataPoints.removeFirst(min(batchSize, pendingDataPoints.count))
        
        do {
            try await apiClient.ingest(points: pointsToUpload)
            await MainActor.run {
                self.lastSyncDate = Date()
            }
            print("Successfully uploaded \(pointsToUpload.count) data points")
        } catch {
            print("Failed to upload batch: \(error)")
            // Re-add points to pending queue for retry
            await MainActor.run {
                self.pendingDataPoints.insert(contentsOf: pointsToUpload, at: 0)
            }
        }
    }
    
    // MARK: - Manual Sync
    
    func syncNow() async {
        await fetchRecentData()
        await uploadBatch()
    }
    
    // MARK: - Mock Data (for simulator)
    
    func generateMockData() {
        let now = Date()
        let mockSamples: [(SignalType, Double)] = [
            (.heartRate, Double.random(in: 60...100)),
            (.heartRateVariability, Double.random(in: 20...80)),
            (.respiratoryRate, Double.random(in: 12...20)),
            (.skinTemperature, Double.random(in: 36.0...37.5))
        ]
        
        for (signalType, value) in mockSamples {
            let dataPoint = DataPoint(
                personId: "U001",
                timestamp: now,
                signalType: signalType,
                value: value,
                unit: signalType.unit,
                source: "mock_device",
                provenance: "mock_generation",
                notes: nil
            )
            
            pendingDataPoints.append(dataPoint)
        }
        
        // Update vitals
        currentVitals.bpm = mockSamples.first { $0.0 == .heartRate }?.1
        currentVitals.hrv = mockSamples.first { $0.0 == .heartRateVariability }?.1
        currentVitals.temp = mockSamples.first { $0.0 == .skinTemperature }?.1
    }
}
