import Foundation
import HealthKit

// MARK: - Core Models

struct Signal: Codable {
    let personId: String
    let timestamp: Date
    let signalType: SignalType
    let value: Double
    let unit: String
    let source: String
    let provenance: String
    let notes: String?
    
    enum CodingKeys: String, CodingKey {
        case personId = "person_id"
        case timestamp
        case signalType = "signal_type"
        case value, unit, source, provenance, notes
    }
}

enum SignalType: String, Codable, CaseIterable {
    case heartRate = "RESTING_HR"
    case heartRateVariability = "HRV_RMSSD"
    case respiratoryRate = "RESP_RATE"
    case skinTemperature = "SKIN_TEMP"
    case sleepEfficiency = "SLEEP_EFFICIENCY"
    case activityLoad = "ACTIVITY_LOAD"
    
    var displayName: String {
        switch self {
        case .heartRate: return "Heart Rate"
        case .heartRateVariability: return "Heart Rate Variability"
        case .respiratoryRate: return "Respiratory Rate"
        case .skinTemperature: return "Skin Temperature"
        case .sleepEfficiency: return "Sleep Efficiency"
        case .activityLoad: return "Activity Load"
        }
    }
    
    var unit: String {
        switch self {
        case .heartRate: return "bpm"
        case .heartRateVariability: return "ms"
        case .respiratoryRate: return "breaths/min"
        case .skinTemperature: return "celsius"
        case .sleepEfficiency: return "ratio"
        case .activityLoad: return "counts"
        }
    }
}

struct DataPoint: Codable {
    let personId: String
    let timestamp: Date
    let signalType: SignalType
    let value: Double
    let unit: String
    let source: String
    let provenance: String
    let notes: String?
    
    enum CodingKeys: String, CodingKey {
        case personId = "person_id"
        case timestamp
        case signalType = "signal_type"
        case value, unit, source, provenance, notes
    }
}

// MARK: - Organ and Band Types

enum Organ: String, Codable, CaseIterable {
    case heart = "heart"
    case brain = "brain"
    case gut = "gut"
    case muscle = "muscle"
    
    var displayName: String {
        switch self {
        case .heart: return "Heart"
        case .brain: return "Brain"
        case .gut: return "Gut"
        case .muscle: return "Muscle"
        }
    }
    
    var color: String {
        switch self {
        case .heart: return "red"
        case .brain: return "blue"
        case .gut: return "orange"
        case .muscle: return "green"
        }
    }
}

enum Band: String, Codable, CaseIterable {
    case green = "green"
    case amber = "amber"
    case red = "red"
    
    var displayName: String {
        return rawValue.capitalized
    }
    
    var color: String {
        return rawValue
    }
}

// MARK: - Insight Models

struct Insight: Codable {
    let organ: Organ
    let score: Double?
    let band: Band?
    let drivers: [String]
    let action: String
    let why: String
}

struct Vitals {
    var bpm: Double?
    var hrv: Double?
    var temp: Double?
    var load: Double?
    
    var isEmpty: Bool {
        return bpm == nil && hrv == nil && temp == nil && load == nil
    }
}

// MARK: - Timeline Models

struct TimelineEntry: Codable {
    let timestamp: Date
    let organs: [Organ: Band]
    
    enum CodingKeys: String, CodingKey {
        case timestamp = "ts"
        case organs
    }
}

// MARK: - System Layers

enum SystemLayer: String, CaseIterable {
    case body = "Body"
    case cardiovascular = "Cardiovascular"
    case neuro = "Neuro"
    case metabolic = "Metabolic"
    
    var organs: [Organ] {
        switch self {
        case .body: return Organ.allCases
        case .cardiovascular: return [.heart]
        case .neuro: return [.brain]
        case .metabolic: return [.gut, .muscle]
        }
    }
}

// MARK: - Micro-Coach Models

struct MicroCoachResult {
    let headline: String
    let steps: [String]
    let eta: String
}

// MARK: - HealthKit Mapping

extension HKQuantityType {
    var signalType: SignalType? {
        switch self {
        case HKQuantityType(.restingHeartRate):
            return .heartRate
        case HKQuantityType(.heartRateVariabilitySDNN):
            return .heartRateVariability
        case HKQuantityType(.respiratoryRate):
            return .respiratoryRate
        case HKQuantityType(.bodyTemperature):
            return .skinTemperature
        default:
            return nil
        }
    }
}

// MARK: - Mock Data

extension Insight {
    static func mock(for organ: Organ) -> Insight {
        let bands: [Band] = [.green, .amber, .red]
        let band = bands.randomElement() ?? .amber
        let score = band == .green ? Double.random(in: 70...100) : 
                   band == .amber ? Double.random(in: 40...69) : 
                   Double.random(in: 0...39)
        
        return Insight(
            organ: organ,
            score: score,
            band: band,
            drivers: ["Sample driver 1", "Sample driver 2"],
            action: "Sample action for \(organ.displayName)",
            why: "Sample explanation for \(organ.displayName) insights"
        )
    }
}

extension TimelineEntry {
    static func mock(for date: Date) -> TimelineEntry {
        let organs = Organ.allCases.reduce(into: [Organ: Band]()) { result, organ in
            result[organ] = Band.allCases.randomElement() ?? .amber
        }
        
        return TimelineEntry(timestamp: date, organs: organs)
    }
}
