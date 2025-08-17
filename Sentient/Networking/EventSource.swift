import Foundation

public final class EventSource {

    public init() {}

    /// Streams VitalsEvent from `/v1/vitals/stream?person_id=...`
    public func vitalsStream(
        baseURL: URL,
        token: String,
        personID: String
    ) -> AsyncThrowingStream<VitalsEvent, Error> {
        AsyncThrowingStream { continuation in
            var comps = URLComponents(url: baseURL.appendingPathComponent("/v1/vitals/stream"), resolvingAgainstBaseURL: false)!
            comps.queryItems = [URLQueryItem(name: "person_id", value: personID)]
            var req = URLRequest(url: comps.url!)
            req.setValue("text/event-stream", forHTTPHeaderField: "Accept")
            req.setValue("no-cache", forHTTPHeaderField: "Cache-Control")
            req.setValue("keep-alive", forHTTPHeaderField: "Connection")
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            req.timeoutInterval = 0

            let task = Task {
                do {
                    let (bytes, response) = try await URLSession.shared.bytes(for: req)
                    guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
                        throw URLError(.badServerResponse)
                    }
                    var buffer = Data()
                    let decoder = JSONDecoder()
                    decoder.dateDecodingStrategy = .iso8601

                    for try await chunk in bytes {
                        buffer.append(chunk)
                        // Frames separated by blank line (\n\n)
                        while let range = buffer.range(of: Data([0x0A, 0x0A])) {
                            let frame = buffer.subdata(in: 0..<range.lowerBound)
                            buffer.removeSubrange(0..<range.upperBound)

                            guard let s = String(data: frame, encoding: .utf8) else { continue }
                            for line in s.split(separator: "\n") {
                                if line.hasPrefix(":") || line.hasPrefix("event:") || line.hasPrefix("id:") { continue }
                                if line.hasPrefix("data:") {
                                    let payload = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
                                    if let data = payload.data(using: .utf8),
                                       let evt = try? decoder.decode(VitalsEvent.self, from: data) {
                                        continuation.yield(evt)
                                    }
                                }
                            }
                        }
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }

            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
