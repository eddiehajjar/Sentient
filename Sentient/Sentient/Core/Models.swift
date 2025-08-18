import Foundation

// MARK: - Core enums

enum Organ: String, Codable, CaseIterable, Identifiable {
    case heart, brain, gut, muscle
    var id: String { rawValue }
}

// MARK: - Insights

struct InsightContrib: Codable, Identifiable {
    var id: String { feature }
    let feature: String
    let weight: Double
    let evidence: String
}

struct Insight: Codable, Identifiable {
    var id: String { organ }
    let organ: String
    let model_version: String
    let score: Int
    let band: String
    let drivers: [String]
    let action: String
    let why: String
    let contribs: [InsightContrib]
}

// The /v1/insights/all endpoint may return [Insight] or { items: [Insight] }.
// We handle both in APIClient, but keep a wrapper here for convenience.
struct InsightsAllWrapper: Codable { let items: [Insight] }

// MARK: - Vitals (SSE)

struct VitalsEvent: Codable, Identifiable {
    var id: UUID = UUID()
    let hr_bpm: Double
    let rr_ms: Double
    let ts: Date
}

// MARK: - Ingest / Export models

struct DataPoint: Codable, Identifiable {
    var id: String { "\(person_id)|\(timestamp.iso8601String())|\(signal_type)" }
    let person_id: String
    let timestamp: Date
    let signal_type: String
    let value: Double
    let unit: String
    let source: String
    let provenance: String
    // Backend may add notes during export; keep it optional to decode NDJSON lines too
    let notes: String? = nil
}

struct IngestResponse: Codable {
    let accepted: Int
    let rejected: Int
    let reasons: [String]
}

// MARK: - Date helpers

enum APIDate {
    static func todayUTC() -> String {
        let df = DateFormatter()
        df.calendar = Calendar(identifier: .iso8601)
        df.locale = Locale(identifier: "en_US_POSIX")
        df.timeZone = TimeZone(secondsFromGMT: 0)
        df.dateFormat = "yyyy-MM-dd"
        return df.string(from: Date())
    }
}

extension Date {
    func iso8601String() -> String {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f.string(from: self)
    }
}
