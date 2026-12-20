import Foundation

/// Executes only HTTP endpoints explicitly declared in a validated extension manifest.
/// This is a native, declarative adapter; it does not load or execute downloaded scripts.
final class ExtensionRuntimeService {
    static let shared = ExtensionRuntimeService()

    private let session: URLSession
    private let maximumResponseBytes = 512 * 1024

    private init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 20
        configuration.timeoutIntervalForResource = 30
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil
        session = URLSession(configuration: configuration)
    }

    /// Runs a GET or POST endpoint using values for its {placeholder} parameters.
    /// POST requests also receive the supplied values as a JSON body.
    func execute(_ endpoint: ExtensionEndpoint, parameters: [String: String] = [:]) async throws -> String {
        let method = endpoint.method.uppercased()
        guard method == "GET" || method == "POST" else {
            throw ExtensionRuntimeError.unsupportedMethod(endpoint.method)
        }

        var resolved = endpoint.urlTemplate
        for name in endpoint.parameterNames {
            guard let value = parameters[name], !value.isEmpty else {
                throw ExtensionRuntimeError.missingParameter(name)
            }
            let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
            guard let encoded = value.addingPercentEncoding(withAllowedCharacters: allowed) else {
                throw ExtensionRuntimeError.invalidParameter(name)
            }
            resolved = resolved.replacingOccurrences(of: "{\(name)}", with: encoded)
        }

        guard !resolved.contains("{"), !resolved.contains("}"),
              let url = URL(string: resolved),
              let scheme = url.scheme?.lowercased(),
              scheme == "https" || (scheme == "http" && (url.host == "localhost" || url.host == "127.0.0.1")),
              url.host != nil else {
            throw ExtensionRuntimeError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json, text/plain, */*", forHTTPHeaderField: "Accept")
        request.setValue("Veyra-Extension-Test/0.3", forHTTPHeaderField: "User-Agent")

        if method == "POST" {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: parameters, options: [.sortedKeys])
        }

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ExtensionRuntimeError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            throw ExtensionRuntimeError.httpStatus(http.statusCode)
        }
        guard data.count <= maximumResponseBytes else {
            throw ExtensionRuntimeError.responseTooLarge
        }
        guard !data.isEmpty else { return "(empty response)" }
        guard let text = String(data: data, encoding: .utf8) else {
            throw ExtensionRuntimeError.nonTextResponse
        }

        // JSON APIs are the primary supported response format. Validate and
        // pretty-print JSON for the endpoint tester while preserving plain text
        // responses for simple public APIs and diagnostics.
        if let json = try? JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed]),
           let formatted = try? JSONSerialization.data(
                withJSONObject: json,
                options: [.prettyPrinted, .sortedKeys, .fragmentsAllowed]
           ),
           let prettyText = String(data: formatted, encoding: .utf8) {
            return prettyText
        }
        return text
    }
}

private extension ExtensionEndpoint {
    var parameterNames: [String] {
        let pattern = #"\{([A-Za-z0-9_]+)\}"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(urlTemplate.startIndex..<urlTemplate.endIndex, in: urlTemplate)
        var seen = Set<String>()
        return regex.matches(in: urlTemplate, range: range).compactMap { match in
            guard let capture = Range(match.range(at: 1), in: urlTemplate) else { return nil }
            let name = String(urlTemplate[capture])
            return seen.insert(name).inserted ? name : nil
        }
    }
}

private enum ExtensionRuntimeError: LocalizedError {
    case unsupportedMethod(String)
    case missingParameter(String)
    case invalidParameter(String)
    case invalidURL
    case invalidResponse
    case httpStatus(Int)
    case responseTooLarge
    case nonTextResponse

    var errorDescription: String? {
        switch self {
        case .unsupportedMethod(let method): return "The HTTP method \(method) is not supported."
        case .missingParameter(let name): return "Enter a value for \(name)."
        case .invalidParameter(let name): return "The value for \(name) could not be encoded."
        case .invalidURL: return "The resolved endpoint URL is invalid or uses an unsupported scheme."
        case .invalidResponse: return "The endpoint did not return a valid HTTP response."
        case .httpStatus(let code): return "The endpoint returned HTTP \(code)."
        case .responseTooLarge: return "The response exceeds the 512 KB test limit."
        case .nonTextResponse: return "The endpoint returned data that is not UTF-8 text or JSON."
        }
    }
}
