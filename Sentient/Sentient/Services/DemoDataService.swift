import Foundation

struct DemoDataService {
    static func samplePayload() -> [[String: Any]] {
        return [
            ["person_id": "demo", "timestamp": "2025-08-17T09:00:00Z", "signal_type": "RESTING_HR", "value": 58, "unit": "bpm", "source": "sim", "provenance": "test"],
            ["person_id": "demo", "timestamp": "2025-08-17T09:00:10Z", "signal_type": "HRV_RMSSD", "value": 62, "unit": "ms", "source": "sim", "provenance": "test"],
            ["person_id": "demo", "timestamp": "2025-08-17T09:00:20Z", "signal_type": "SKIN_TEMP", "value": 36.6, "unit": "C", "source": "sim", "provenance": "test"],
            ["person_id": "demo", "timestamp": "2025-08-17T09:00:30Z", "signal_type": "SLEEP_EFFICIENCY", "value": 0.92, "unit": "ratio", "source": "sim", "provenance": "test"],
            ["person_id": "demo", "timestamp": "2025-08-17T09:00:40Z", "signal_type": "ACTIVITY_LOAD", "value": 350, "unit": "a.u.", "source": "sim", "provenance": "test"]
        ]
    }
}
