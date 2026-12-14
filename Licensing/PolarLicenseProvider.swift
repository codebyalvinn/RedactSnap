import Foundation

/// Aktivasi lewat Polar customer portal (tanpa header auth).
struct PolarLicenseProvider: LicenseProvider {
    let configuration: LicenseConfiguration

    func activate(key: String, label: String) async throws -> LicenseActivation {
        let request = try makeRequest(key: key, label: label)
        // Ephemeral: tanpa cache dan cookie di disk; sesi dibuang setelah satu request.
        let sessionConfiguration = URLSessionConfiguration.ephemeral
        sessionConfiguration.timeoutIntervalForRequest = 15
        let session = URLSession(configuration: sessionConfiguration)
        defer { session.finishTasksAndInvalidate() }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw LicenseError.offline
        }
        guard let http = response as? HTTPURLResponse else { throw LicenseError.server }
        return try Self.parse(status: http.statusCode, data: data)
    }

    func makeRequest(key: String, label: String) throws -> URLRequest {
        var request = URLRequest(url: configuration.apiBase
            .appendingPathComponent("v1/customer-portal/license-keys/activate"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: [
            "key": key,
            "organization_id": configuration.organizationID,
            "label": label
        ])
        return request
    }

    static func parse(status: Int, data: Data) throws -> LicenseActivation {
        switch status {
        case 200..<300:
            guard let activation = try? JSONDecoder().decode(LicenseActivation.self, from: data),
                  !activation.id.isEmpty else { throw LicenseError.server }
            return activation
        case 403: throw LicenseError.refused
        case 404: throw LicenseError.unknownKey
        case 422: throw LicenseError.invalidKey
        default: throw LicenseError.server
        }
    }
}
