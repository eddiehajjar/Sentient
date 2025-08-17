import Foundation

final class APIClient {

    // MARK: - Shared JSON coders

    private func decoder() -> JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }

    private func encoder() -> JSONEncoder {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        return e
    }

    private func authedRequest(url: URL, token: String, accept: String = "application/json") -> URLRequest {
        var req = URLRequest(url: url)
        req.setValue(accept, forHTTPHeaderField: "Accept")
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return req
    }

    // MARK: - Service & Health

    /// GET /v1/health
    func health(baseURL: URL) async throws -> [String: Any] {
        var req = URLRequest(url: baseURL.appendingPathComponent("/v1/health"))
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return (try? JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
    }

    /// GET /v1/version (auth)
    func version(baseURL: URL, token: String) async throws -> [String: Any] {
        let req = authedRequest(url: baseURL.appendingPathComponent("/v1/version"), token: token)
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return (try? JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
    }

    // MARK: - Insights

    /// GET /v1/insights/all?person_id=&date=
    /// Supports three shapes:
    /// 1) [Insight]
    /// 2) { "items": [Insight] }
    /// 3) { "person_id": "...", "date": "YYYY-MM-DD", "organs": { "heart": Insight, ... } }
    func insightsAll(baseURL: URL, token: String, personID: String, date: String) async throws -> [Insight] {
        var comps = URLComponents(url: baseURL.appendingPathComponent("/v1/insights/all"), resolvingAgainstBaseURL: false)!
        comps.queryItems = [
            URLQueryItem(name: "person_id", value: personID),
            URLQueryItem(name: "date", value: date)
        ]
        let req = authedRequest(url: comps.url!, token: token)
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let dec = decoder()

        // Try 1) plain array
        if let arr = try? dec.decode([Insight].self, from: data) {
            return arr
        }

        // Try 2) { items: [...] }
        struct ItemsWrap: Codable { let items: [Insight] }
        if let wrap = try? dec.decode(ItemsWrap.self, from: data) {
            return wrap.items
        }

        // Try 3) { organs: { <organ>: Insight, ... } }
        struct OrgansEnvelope: Codable {
            let person_id: String
            let date: String
            let organs: [String: Insight]
        }
        if let env = try? dec.decode(OrgansEnvelope.self, from: data) {
            // Values already include "organ" etc; just return in stable order (by organ name)
            return env.organs.keys.sorted().compactMap { env.organs[$0] }
        }

        // If none matched, throw to surface payload in logs
        throw URLError(.cannotParseResponse)
    }

    /// GET /v1/insights/explain/{organ}?person_id=&date=
    func explain(baseURL: URL, token: String, organ: Organ, personID: String, date: String) async throws -> Insight {
        var comps = URLComponents(url: baseURL.appendingPathComponent("/v1/insights/explain/\(organ.rawValue)"), resolvingAgainstBaseURL: false)!
        comps.queryItems = [
            URLQueryItem(name: "person_id", value: personID),
            URLQueryItem(name: "date", value: date)
        ]
        let req = authedRequest(url: comps.url!, token: token)
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try decoder().decode(Insight.self, from: data)
    }

    // MARK: - Baseline

    /// GET /v1/baseline?person_id=
    func baseline(baseURL: URL, token: String, personID: String) async throws -> [String: Any] {
        var comps = URLComponents(url: baseURL.appendingPathComponent("/v1/baseline"), resolvingAgainstBaseURL: false)!
        comps.queryItems = [URLQueryItem(name: "person_id", value: personID)]
        let req = authedRequest(url: comps.url!, token: token)
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return (try? JSONSerialization.jsonObject(with: data) as? [String: Any]) ?? [:]
    }

    // MARK: - Ingest (POST) and Export (NDJSON)

    /// POST /v1/ingest
    func ingest(baseURL: URL, token: String, points: [DataPoint]) async throws -> IngestResponse {
        let url = baseURL.appendingPathComponent("/v1/ingest")
        var req = authedRequest(url: url, token: token)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try encoder().encode(points)
        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try decoder().decode(IngestResponse.self, from: data)
    }

    /// GET /v1/export/day?person_id=&date=  (NDJSON → [DataPoint])
    func exportDay(baseURL: URL, personID: String, date: String) async throws -> [DataPoint] {
        var comps = URLComponents(url: baseURL.appendingPathComponent("/v1/export/day"), resolvingAgainstBaseURL: false)!
        comps.queryItems = [
            URLQueryItem(name: "person_id", value: personID),
            URLQueryItem(name: "date", value: date)
        ]
        var req = URLRequest(url: comps.url!)
        req.setValue("application/x-ndjson", forHTTPHeaderField: "Accept")

        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let dec = decoder()
        var results: [DataPoint] = []
        for line in String(decoding: data, as: UTF8.self).split(whereSeparator: \.isNewline) {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, let ld = trimmed.data(using: .utf8) else { continue }
            if let obj = try? dec.decode(DataPoint.self, from: ld) {
                results.append(obj)
            }
        }
        return results
    }
}
