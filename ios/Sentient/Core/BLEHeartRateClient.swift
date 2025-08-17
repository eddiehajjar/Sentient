import Foundation
import CoreBluetooth
import Combine

class BLEHeartRateClient: NSObject, ObservableObject {
    private var centralManager: CBCentralManager!
    private var peripheral: CBPeripheral?
    
    @Published var isScanning = false
    @Published var isConnected = false
    @Published var currentBPM: Double = 0
    @Published var availableDevices: [CBPeripheral] = []
    
    private var heartRateCharacteristic: CBCharacteristic?
    private var cancellables = Set<AnyCancellable>()
    
    // Heart Rate Service UUID
    private let heartRateServiceUUID = CBUUID(string: "180D")
    private let heartRateMeasurementUUID = CBUUID(string: "2A37")
    
    override init() {
        super.init()
        centralManager = CBCentralManager(delegate: self, queue: nil)
    }
    
    // MARK: - Public Methods
    
    func startScanning() {
        guard centralManager.state == .poweredOn else {
            print("Bluetooth is not available")
            return
        }
        
        isScanning = true
        availableDevices.removeAll()
        
        // Scan for heart rate devices
        centralManager.scanForPeripherals(
            withServices: [heartRateServiceUUID],
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: false]
        )
        
        // Stop scanning after 10 seconds
        DispatchQueue.main.asyncAfter(deadline: .now() + 10) { [weak self] in
            self?.stopScanning()
        }
    }
    
    func stopScanning() {
        centralManager.stopScan()
        isScanning = false
    }
    
    func connect(to peripheral: CBPeripheral) {
        self.peripheral = peripheral
        centralManager.connect(peripheral, options: nil)
    }
    
    func disconnect() {
        if let peripheral = peripheral {
            centralManager.cancelPeripheralConnection(peripheral)
        }
    }
    
    // MARK: - Mock Data (for simulator)
    
    func startMockHeartRate() {
        guard TARGET_OS_SIMULATOR != 0 else { return }
        
        Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                // Simulate realistic heart rate variations
                let baseRate = 70.0
                let variation = Double.random(in: -10...15)
                self?.currentBPM = max(40, baseRate + variation)
            }
            .store(in: &cancellables)
        
        isConnected = true
    }
}

// MARK: - CBCentralManagerDelegate

extension BLEHeartRateClient: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn:
            print("Bluetooth is powered on")
        case .poweredOff:
            print("Bluetooth is powered off")
            isConnected = false
        case .unsupported:
            print("Bluetooth is not supported")
        case .unauthorized:
            print("Bluetooth authorization denied")
        case .resetting:
            print("Bluetooth is resetting")
        case .unknown:
            print("Bluetooth state is unknown")
        @unknown default:
            print("Unknown Bluetooth state")
        }
    }
    
    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String : Any], rssi RSSI: NSNumber) {
        if !availableDevices.contains(where: { $0.identifier == peripheral.identifier }) {
            availableDevices.append(peripheral)
        }
    }
    
    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        print("Connected to \(peripheral.name ?? "Unknown Device")")
        isConnected = true
        isScanning = false
        
        peripheral.delegate = self
        peripheral.discoverServices([heartRateServiceUUID])
    }
    
    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        print("Failed to connect to \(peripheral.name ?? "Unknown Device"): \(error?.localizedDescription ?? "Unknown error")")
        isConnected = false
    }
    
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        print("Disconnected from \(peripheral.name ?? "Unknown Device")")
        isConnected = false
        currentBPM = 0
        heartRateCharacteristic = nil
    }
}

// MARK: - CBPeripheralDelegate

extension BLEHeartRateClient: CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard error == nil else {
            print("Error discovering services: \(error!.localizedDescription)")
            return
        }
        
        for service in peripheral.services ?? [] {
            if service.uuid == heartRateServiceUUID {
                peripheral.discoverCharacteristics([heartRateMeasurementUUID], for: service)
            }
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard error == nil else {
            print("Error discovering characteristics: \(error!.localizedDescription)")
            return
        }
        
        for characteristic in service.characteristics ?? [] {
            if characteristic.uuid == heartRateMeasurementUUID {
                heartRateCharacteristic = characteristic
                peripheral.setNotifyValue(true, for: characteristic)
                print("Subscribed to heart rate measurements")
            }
        }
    }
    
    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard error == nil else {
            print("Error updating characteristic value: \(error!.localizedDescription)")
            return
        }
        
        if characteristic.uuid == heartRateMeasurementUUID {
            parseHeartRateData(characteristic.value)
        }
    }
    
    private func parseHeartRateData(_ data: Data?) {
        guard let data = data else { return }
        
        // Heart Rate Measurement format according to Bluetooth specification
        // First byte contains flags
        let flags = data[0]
        let isUInt16 = (flags & 0x01) != 0
        let hasEnergyExpended = (flags & 0x08) != 0
        let hasRRIntervals = (flags & 0x10) != 0
        
        var offset = 1
        
        // Parse heart rate value
        var heartRate: UInt16 = 0
        if isUInt16 {
            heartRate = data.withUnsafeBytes { $0.load(fromByteOffset: offset, as: UInt16.self) }
            offset += 2
        } else {
            heartRate = UInt16(data[offset])
            offset += 1
        }
        
        // Update current BPM
        DispatchQueue.main.async {
            self.currentBPM = Double(heartRate)
        }
        
        // Skip energy expended if present
        if hasEnergyExpended {
            offset += 2
        }
        
        // Parse RR intervals if present (for HRV calculation)
        if hasRRIntervals {
            let rrCount = (data.count - offset) / 2
            var rrIntervals: [Double] = []
            
            for i in 0..<rrCount {
                let rrValue = data.withUnsafeBytes { $0.load(fromByteOffset: offset + i * 2, as: UInt16.self) }
                rrIntervals.append(Double(rrValue) / 1024.0) // Convert to seconds
            }
            
            // Calculate HRV (RMSSD) if we have enough data
            if rrIntervals.count > 1 {
                let hrv = calculateRMSSD(rrIntervals)
                print("HRV (RMSSD): \(hrv) ms")
            }
        }
    }
    
    private func calculateRMSSD(_ rrIntervals: [Double]) -> Double {
        guard rrIntervals.count > 1 else { return 0 }
        
        var sumSquaredDiffs: Double = 0
        for i in 1..<rrIntervals.count {
            let diff = rrIntervals[i] - rrIntervals[i-1]
            sumSquaredDiffs += diff * diff
        }
        
        let meanSquaredDiff = sumSquaredDiffs / Double(rrIntervals.count - 1)
        return sqrt(meanSquaredDiff) * 1000 // Convert to milliseconds
    }
}
