import Foundation

/// Future authenticated HTTP client boundary using URLSession and Codable.
///
/// Production County backend endpoints are intentionally NOT hardcoded in this scaffold.
/// During GRD Foundation Waves, concrete repository adapters will call this client
/// using tokens managed by `SecureTokenStore`.
public protocol HTTPClientProtocol: Sendable {
    func send<Response: Decodable>(_ request: URLRequest, as type: Response.Type) async throws -> Response
}

public final class URLSessionHTTPClient: HTTPClientProtocol, Sendable {
    private let session: URLSession
    private let decoder: JSONDecoder

    public init(session: URLSession = .shared) {
        self.session = session
        let jsonDecoder = JSONDecoder()
        jsonDecoder.dateDecodingStrategy = .iso8601
        self.decoder = jsonDecoder
    }

    public func send<Response: Decodable>(_ request: URLRequest, as type: Response.Type) async throws -> Response {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw AppError.networkUnavailable
        }
        guard (200...299).contains(http.statusCode) else {
            if http.statusCode == 401 {
                throw AppError.sessionExpired
            }
            if http.statusCode == 403 {
                throw AppError.unauthorizedResource
            }
            throw AppError.synchronizationFailed("HTTP status \(http.statusCode)")
        }
        return try decoder.decode(Response.self, from: data)
    }
}
