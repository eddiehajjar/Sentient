import Foundation
import Combine

class VitalsSSE: ObservableObject {
    @Published var bpm: Double?
    @Published var hrv: Double?
    @Published var temp: Double?
    @Published var load: Double?
    @Published var isConnected = false
    
    private var dataTask: URLSessionDataTask?
    private var session: URLSession
    private var reconnectTimer: Timer?
    private var reconnectAttempts = 0
    private let maxReconnectAttempts = 5
    private let baseReconnectDelay: TimeInterval = 1.0
    
    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        self.session = URLSession(configuration: config)
    }
    
    func connect(personId: String, baseURL: String) {
        disconnect()
        
        guard let url = URL(string: "\(baseURL)/v1/vitals/stream?person_id=\(personId)") else {
            print("Invalid URL for vitals stream")
            return
        }
        
        var request = URLRequest(url: url)
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        
        dataTask = session.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                if let error = error {
                    print("Vitals SSE error: \(error)")
                    self?.isConnected = false
                    self?.scheduleReconnect()
                    return
                }
                
                guard let data = data else {
                    self?.isConnected = false
                    self?.scheduleReconnect()
                    return
                }
                
                self?.processSSEData(data)
            }
        }
        
        dataTask?.resume()
        isConnected = true
        reconnectAttempts = 0
    }
    
    func disconnect() {
        dataTask?.cancel()
        dataTask = nil
        reconnectTimer?.invalidate()
        reconnectTimer = nil
        isConnected = false
    }
    
    private func processSSEData(_ data: Data) {
        guard let string = String(data: data, encoding: .utf8) else { return }
        
        let lines = string.components(separatedBy: .newlines)
        
        for line in lines {
            if line.hasPrefix("data: ") {
                let jsonString = String(line.dropFirst(6)) // Remove "data: " prefix
                parseVitalsJSON(jsonString)
            }
        }
    }
    
    private func parseVitalsJSON(_ jsonString: String) {
        guard let data = jsonString.data(using: .utf8) else { return }
        
        do {
            let decoder = JSONDecoder()
            let vitals = try decoder.decode(VitalsData.self, from: data)
            
            DispatchQueue.main.async {
                self.bpm = vitals.bpm
                self.hrv = vitals.hrv
                self.temp = vitals.temp
                self.load = vitals.load
            }
        } catch {
            print("Failed to parse vitals JSON: \(error)")
        }
    }
    
    private func scheduleReconnect() {
        guard reconnectAttempts < maxReconnectAttempts else {
            print("Max reconnect attempts reached")
            return
        }
        
        let delay = baseReconnectDelay * pow(2.0, Double(reconnectAttempts))
        reconnectTimer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { [weak self] _ in
            self?.reconnectAttempts += 1
            // Reconnect with current personId and baseURL
            // This would need to be stored or passed back
        }
    }
    
    deinit {
        disconnect()
    }
}

// MARK: - Vitals Data Model

struct VitalsData: Codable {
    let bpm: Double
    let hrv: Double
    let temp: Double
    let load: Double
    let ts: String
}
