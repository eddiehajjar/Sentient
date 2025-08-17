import Foundation

class APIClient: ObservableObject {
    var baseURL: String {
        // Check @AppStorage first, then Info.plist, then fallback
        if let storedBase = UserDefaults.standard.string(forKey: "apiBase"), !storedBase.isEmpty {
            return storedBase
        }
        if let apiBase = Bundle.main.object(forInfoDictionaryKey: "API_BASE") as? String {
            return apiBase
        }
        return "http://127.0.0.1:8000"
    }
    
    private var apiToken: String? {
        // Check @AppStorage first, then Info.plist
        if let storedToken = UserDefaults.standard.string(forKey: "apiToken"), !storedToken.isEmpty {
            return storedToken
        }
        return Bundle.main.object(forInfoDictionaryKey: "API_TOKEN") as? String
    }
    
    private let session: URLSession
    
    @Published var isOnline: Bool = false
    
    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 10
        config.timeoutIntervalForResource = 30
        self.session = URLSession(configuration: config)
        
        // Start health monitoring
        startHealthMonitoring()
    }
    
    // MARK: - Health Monitoring
    
    private func startHealthMonitoring() {
        Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { _ in
            Task {
                await self.checkHealth()
            }
        }
    }
    
    private func checkHealth() async {
        do {
            let url = URL(string: "\(baseURL)/v1/health")!
            let (_, response) = try await session.data(from: url)
            
            await MainActor.run {
                self.isOnline = (response as? HTTPURLResponse)?.statusCode == 200
            }
        } catch {
            await MainActor.run {
                self.isOnline = false
            }
        }
    }
    
    // MARK: - Data Ingestion
    
    func ingest(points: [DataPoint]) async throws {
        let url = URL(string: "\(baseURL)/v1/ingest")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Add bearer token for protected endpoint
        if let token = apiToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        request.httpBody = try encoder.encode(points)
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            let errorMessage = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw APIError.serverError(httpResponse.statusCode, errorMessage)
        }
    }
    
    // MARK: - Insights
    
    func insightsAll(personId: String, date: Date, fallback: Bool = true) async throws -> [Organ: Insight] {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        let dateString = dateFormatter.string(from: date)
        
        let urlString = "\(baseURL)/v1/insights/all?person_id=\(personId)&date=\(dateString)&fallback=\(fallback)"
        guard let url = URL(string: urlString) else {
            throw APIError.invalidURL
        }
        
        let (data, response) = try await session.data(from: url)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            let errorMessage = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw APIError.serverError(httpResponse.statusCode, errorMessage)
        }
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        
        let response = try decoder.decode(InsightsResponse.self, from: data)
        return response.organs
    }
    
    func insightsRange(personId: String, start: Date, end: Date, step: String = "hour") async throws -> [TimelineEntry] {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        let startString = dateFormatter.string(from: start)
        let endString = dateFormatter.string(from: end)
        
        let urlString = "\(baseURL)/v1/insights/batch?person_id=\(personId)&start=\(startString)&end=\(endString)"
        guard let url = URL(string: urlString) else {
            throw APIError.invalidURL
        }
        
        let (data, response) = try await session.data(from: url)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            let errorMessage = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw APIError.serverError(httpResponse.statusCode, errorMessage)
        }
        
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        
        let response = try decoder.decode(BatchInsightsResponse.self, from: data)
        return response.days
    }
    
    // MARK: - PDF Report
    
    func reportPDF(personId: String, date: Date) async throws -> Data {
        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"
        let dateString = dateFormatter.string(from: date)
        
        let urlString = "\(baseURL)/v1/report/pdf?person_id=\(personId)&date=\(dateString)"
        guard let url = URL(string: urlString) else {
            throw APIError.invalidURL
        }
        
        var request = URLRequest(url: url)
        
        // Add bearer token for protected endpoint
        if let token = apiToken {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        guard httpResponse.statusCode == 200 else {
            let errorMessage = String(data: data, encoding: .utf8) ?? "Unknown error"
            throw APIError.serverError(httpResponse.statusCode, errorMessage)
        }
        
        return data
    }
    
    // MARK: - Mock Data (for simulator)
    
    func mockInsightsAll(personId: String, date: Date) async throws -> [Organ: Insight] {
        // Simulate network delay
        try await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
        
        return Organ.allCases.reduce(into: [Organ: Insight]()) { result, organ in
            result[organ] = Insight.mock(for: organ)
        }
    }
    
    func mockInsightsRange(personId: String, start: Date, end: Date) async throws -> [TimelineEntry] {
        // Simulate network delay
        try await Task.sleep(nanoseconds: 300_000_000) // 0.3 seconds
        
        var entries: [TimelineEntry] = []
        var currentDate = start
        
        while currentDate <= end {
            entries.append(TimelineEntry.mock(for: currentDate))
            currentDate = Calendar.current.date(byAdding: .hour, value: 1, to: currentDate) ?? currentDate
        }
        
        return entries
    }
}

// MARK: - Response Models

struct InsightsResponse: Codable {
    let personId: String
    let date: String
    let organs: [Organ: Insight]
    
    enum CodingKeys: String, CodingKey {
        case personId = "person_id"
        case date, organs
    }
}

struct BatchInsightsResponse: Codable {
    let personId: String
    let start: String
    let end: String
    let days: [TimelineEntry]
    
    enum CodingKeys: String, CodingKey {
        case personId = "person_id"
        case start, end, days
    }
}

// MARK: - Errors

enum APIError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case serverError(Int, String)
    case networkError(Error)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .invalidResponse:
            return "Invalid response from server"
        case .serverError(let code, let message):
            return "Server error \(code): \(message)"
        case .networkError(let error):
            return "Network error: \(error.localizedDescription)"
        }
    }
}
