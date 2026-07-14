import Foundation

/// Talks to the Iron Log Vercel proxy (`iron-log-proxy/api/claude.js`), never to
/// the Anthropic API directly — the API key lives only on the proxy. (CLAUDE.md §5/§7.)
///
/// Set `baseURL` to your deployed proxy URL once it's live. Until then, calls
/// throw `ProxyError.notConfigured` and callers fall back to local state, so the
/// rest of the app is fully usable without the proxy wired up.
actor ClaudeProxyClient {
    static let shared = ClaudeProxyClient()

    /// Deployed Vercel proxy (stable production alias):
    ///   URL(string: "https://ironlog-beryl.vercel.app/api/claude")
    /// Intentionally nil for now so the app makes ZERO Claude calls (no token
    /// spend) while the AI regeneration loop is unbuilt and the app is handed to
    /// another user. Flip to the URL above once regeneration is built + gated.
    private let baseURL: URL? = nil

    enum Intent: String {
        case regeneratePlan = "regenerate_plan"
        case incorporateEquipment = "incorporate_equipment"
        case swapForLimitation = "swap_for_limitation"
    }

    enum ProxyError: LocalizedError {
        case notConfigured
        case badResponse(status: Int, message: String)
        case decoding

        var errorDescription: String? {
            switch self {
            case .notConfigured:
                return "The Claude proxy URL isn't set yet. Plan changes are applied locally only."
            case let .badResponse(status, message):
                return "Proxy error \(status): \(message)"
            case .decoding:
                return "Couldn't read the proxy response."
            }
        }
    }

    private struct RequestBody: Encodable {
        let intent: String
        let system: String?
        let messages: [Message]
        let max_tokens: Int
    }

    struct Message: Codable {
        let role: String
        let content: String
    }

    private struct ResponseBody: Decodable {
        let text: String
    }

    /// Low-level call: send a system prompt + messages under an intent, get text back.
    func send(intent: Intent, system: String?, messages: [Message], maxTokens: Int = 16000) async throws -> String {
        guard let baseURL else { throw ProxyError.notConfigured }

        var request = URLRequest(url: baseURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(
            RequestBody(intent: intent.rawValue, system: system, messages: messages, max_tokens: maxTokens)
        )

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw ProxyError.decoding }
        guard (200..<300).contains(http.statusCode) else {
            let message = String(data: data, encoding: .utf8) ?? ""
            throw ProxyError.badResponse(status: http.statusCode, message: message)
        }
        guard let body = try? JSONDecoder().decode(ResponseBody.self, from: data) else {
            throw ProxyError.decoding
        }
        return body.text
    }

    // MARK: High-level intents
    //
    // Each returns Claude's raw text; the caller parses the plan JSON out of it.
    // Prompt construction lives with the plan model so the schema stays in one place.

    func regeneratePlan(prompt: String, system: String) async throws -> String {
        try await send(intent: .regeneratePlan, system: system,
                       messages: [Message(role: "user", content: prompt)])
    }

    func incorporateEquipment(prompt: String, system: String) async throws -> String {
        try await send(intent: .incorporateEquipment, system: system,
                       messages: [Message(role: "user", content: prompt)])
    }

    func swapForLimitation(prompt: String, system: String) async throws -> String {
        try await send(intent: .swapForLimitation, system: system,
                       messages: [Message(role: "user", content: prompt)])
    }
}
