import Foundation
import Combine

@MainActor
final class AppState: ObservableObject {

    // MARK: - Stored keys
    private let kBaseURL = "sentient.baseURL"
    private let kToken = "sentient.token"
    private let kPerson = "sentient.person"

    // MARK: - Configurable settings
    @Published var baseURL: URL = {
        if let s = UserDefaults.standard.string(forKey: "sentient.baseURL"),
           let u = URL(string: s) { return u }
        return URL(string: "http://127.0.0.1:8000")!
    }()

    @Published var token: String = {
        UserDefaults.standard.string(forKey: "sentient.token") ?? "dev-local-token-123"
    }()

    @Published var personID: String = {
        UserDefaults.standard.string(forKey: "sentient.person") ?? "demo"
    }()

    // MARK: - Live state
    @Published var insights: [Insight] = []
    @Published var selectedInsight: Insight?
    @Published var vitals: [VitalsEvent] = []
    @Published var exportPoints: [DataPoint] = []

    private let api = APIClient()
    private let eventSource = EventSource()
    private var streamTask: Task<Void, Never>? = nil
    private let vitalsMax = 256

    override init() {
        super.init()
        // Persist on change
        Task { @MainActor in
            for await _ in $baseURL.values { UserDefaults.standard.set(self.baseURL.absoluteString, forKey: self.kBaseURL) }
        }
        Task { @MainActor in
            for await _ in $token.values { UserDefaults.standard.set(self.token, forKey: self.kToken) }
        }
        Task { @MainActor in
            for await _ in $personID.values { UserDefaults.standard.set(self.personID, forKey: self.kPerson) }
        }
    }

    // MARK: - Utilities
    private func jsonDecoder() -> JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }
    private func jsonEncoder() -> JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }

    // MARK: - Refresh insights
    func refreshInsights() async {
        do {
            let all = try await api.insightsAll(
                baseURL: baseURL,
                token: token,
                personID: personID,
                date: APIDate.todayUTC()
            )
            insights = all
        } catch {
            print("⚠️ Failed to fetch insights: \(error)")
        }
    }

    // MARK: - Explain one organ
    func explain(organ: Organ) async {
        do {
            let res = try await api.explain(
                baseURL: baseURL,
                token: token,
                organ: organ,
                personID: personID,
                date: APIDate.todayUTC()
            )
            selectedInsight = res
        } catch {
            print("⚠️ Failed to explain organ: \(error)")
        }
    }

    // MARK: - Export a day
    func fetchExport() async {
        do {
            let pts = try await api.exportDay(
                baseURL: baseURL,
                personID: personID,
                date: APIDate.todayUTC()
            )
            exportPoints = pts
        } catch {
            print("⚠️ Export failed: \(error)")
        }
    }

    // MARK: - Ingest helpers
    /// Ingest already-typed points
    func ingest(points: [DataPoint]) async -> Result<IngestResponse, Error> {
        do {
            let res = try await api.ingest(baseURL: baseURL, token: token, points: points)
            return .success(res)
        } catch {
            return .failure(error)
        }
    }

    /// Build demo points from DemoDataService payload and ingest them.
    /// Returns the number of accepted points on success.
    func ingestDemo() async -> Result<Int, Error> {
        do {
            // 1) Get demo dictionaries
            let dicts = DemoDataService.samplePayload()

            // 2) Serialize to JSON and decode into [DataPoint]
            let data = try JSONSerialization.data(withJSONObject: dicts, options: [])
            var points = try jsonDecoder().decode([DataPoint].self, from: data)

            // 3) Adjust person_id to current state
            points = points.map {
                DataPoint(
                    person_id: self.personID,
                    timestamp: $0.timestamp,
                    signal_type: $0.signal_type,
                    value: $0.value,
                    unit: $0.unit,
                    source: $0.source,
                    provenance: $0.provenance
                )
            }

            // 4) POST to /v1/ingest
            let res = try await api.ingest(baseURL: baseURL, token: token, points: points)
            return .success(res.accepted)
        } catch {
            return .failure(error)
        }
    }

    // MARK: - Stream vitals with auto-reconnect
    func startStreamingVitals() {
        stopStreamingVitals() // ensure only one streamer
        vitals.removeAll(keepingCapacity: true)

        streamTask = Task { [weak self] in
            guard let self = self else { return }
            var attempt = 0
            while !Task.isCancelled {
                do {
                    attempt = 0 // reset on successful connect
                    for try await evt in self.eventSource.vitalsStream(
                        baseURL: self.baseURL,
                        token: self.token,
                        personID: self.personID
                    ) {
                        guard !Task.isCancelled else { break }
                        await MainActor.run {
                            self.vitals.append(evt)
                            if self.vitals.count > self.vitalsMax {
                                self.vitals.removeFirst(self.vitals.count - self.vitalsMax)
                            }
                        }
                    }
                    // stream ended normally — small delay then reconnect
                    try await Task.sleep(nanoseconds: 300_000_000)
                } catch {
                    // backoff with cap (0.5s, 1s, 2s, 4s, max 5s)
                    attempt += 1
                    let delay = min(5.0, pow(2.0, Double(attempt)) * 0.5)
                    print("⚠️ SSE error: \(error). Reconnecting in \(delay)s…")
                    try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                }
            }
        }
    }

    func stopStreamingVitals() {
        streamTask?.cancel()
        streamTask = nil
    }
}
