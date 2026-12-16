import Foundation

struct GeminiCall {
    var name: String
    var id: String?
    var args: [String: Any]
}

struct GeminiReply {
    /// Model parts, unchanged, including thought signatures. Gemini 3 rejects the
    /// next turn if a function-call part is rebuilt or its signature is dropped.
    var parts: [[String: Any]]
    var text: String
    var calls: [GeminiCall]
    var finishReason: String?
}

struct GeminiFailure: Error {
    var text: String
    var opensAppSettings: Bool
    var retryWithoutThinking: Bool
}

enum GeminiClient {
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 90
        configuration.timeoutIntervalForResource = 120
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: configuration)
    }()

    static func generate(
        contents: [[String: Any]],
        system: String,
        model: String,
        apiKey: String,
        language: AppLanguage
    ) async throws -> GeminiReply {
        do {
            return try await request(
                contents: contents,
                system: system,
                model: model,
                apiKey: apiKey,
                language: language,
                thinking: true
            )
        } catch let failure as GeminiFailure where failure.retryWithoutThinking {
            return try await request(
                contents: contents,
                system: system,
                model: model,
                apiKey: apiKey,
                language: language,
                thinking: false
            )
        }
    }

    private static func request(
        contents: [[String: Any]],
        system: String,
        model: String,
        apiKey: String,
        language: AppLanguage,
        thinking: Bool
    ) async throws -> GeminiReply {
        guard GeminiConfig.isValidModel(model),
              let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent")
        else {
            throw GeminiFailure(
                text: Copy.modelMissing(model, language),
                opensAppSettings: true,
                retryWithoutThinking: false
            )
        }

        let declarations = await ToolCatalog.declarations()
        var body: [String: Any] = [
            "systemInstruction": ["parts": [["text": system]]],
            "contents": contents,
            "tools": [["functionDeclarations": declarations]]
        ]
        if thinking {
            body["generationConfig"] = ["thinkingConfig": ["thinkingLevel": "LOW"]]
        }
        guard JSONSerialization.isValidJSONObject(body) else {
            throw GeminiFailure(
                text: Copy.text(.genericError, language),
                opensAppSettings: false,
                retryWithoutThinking: false
            )
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-goog-api-key")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError {
            throw GeminiFailure(
                text: networkText(error, language: language),
                opensAppSettings: false,
                retryWithoutThinking: false
            )
        }

        let http = response as? HTTPURLResponse
        let statusCode = http?.statusCode ?? 0
        let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        if let error = root["error"] as? [String: Any], statusCode != 200 || root["candidates"] == nil {
            throw map(statusCode: statusCode, error: error, model: model, apiKey: apiKey, language: language)
        }
        if statusCode != 200 {
            throw GeminiFailure(
                text: Copy.withGoogle(Copy.text(.genericError, language), google: snippet(data, hiding: apiKey), language: language),
                opensAppSettings: false,
                retryWithoutThinking: false
            )
        }
        if let feedback = root["promptFeedback"] as? [String: Any], feedback["blockReason"] != nil {
            throw GeminiFailure(text: Copy.text(.blocked, language), opensAppSettings: false, retryWithoutThinking: false)
        }
        guard let candidates = root["candidates"] as? [[String: Any]], let candidate = candidates.first else {
            throw GeminiFailure(text: Copy.text(.emptyReply, language), opensAppSettings: false, retryWithoutThinking: false)
        }
        let finish = candidate["finishReason"] as? String
        if finish == "SAFETY" || finish == "RECITATION" {
            throw GeminiFailure(text: Copy.text(.blocked, language), opensAppSettings: false, retryWithoutThinking: false)
        }
        let content = candidate["content"] as? [String: Any]
        let parts = (content?["parts"] as? [Any])?.compactMap { $0 as? [String: Any] } ?? []
        return GeminiReply(parts: parts, text: visibleText(parts), calls: calls(in: parts), finishReason: finish)
    }

    private static func visibleText(_ parts: [[String: Any]]) -> String {
        parts.compactMap { part -> String? in
            if part["thought"] as? Bool == true { return nil }
            if part["functionCall"] != nil { return nil }
            guard let text = part["text"] as? String else { return nil }
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }.joined(separator: "\n")
    }

    private static func calls(in parts: [[String: Any]]) -> [GeminiCall] {
        parts.compactMap { part in
            guard let call = part["functionCall"] as? [String: Any],
                  let name = call["name"] as? String else { return nil }
            let args = call["args"] as? [String: Any] ?? [:]
            let id = (call["id"] as? String) ?? (call["callId"] as? String)
            return GeminiCall(name: name, id: id, args: args)
        }
    }

    private static func map(
        statusCode: Int,
        error: [String: Any],
        model: String,
        apiKey: String,
        language: AppLanguage
    ) -> GeminiFailure {
        let status = (error["status"] as? String) ?? ""
        let message = redact(((error["message"] as? String) ?? ""), key: apiKey)
        let lower = message.lowercased()
        let friendly: String
        var opensSettings = false
        var retryThinking = false

        if lower.contains("thought signature") || lower.contains("thought_signature") {
            friendly = Copy.text(.thoughtSignature, language)
            opensSettings = true
        } else if lower.contains("thinking") {
            friendly = Copy.text(.genericError, language)
            retryThinking = true
        } else if statusCode == 401 || status == "UNAUTHENTICATED" || lower.contains("api key") || lower.contains("api_key") {
            friendly = Copy.text(.badKey, language)
            opensSettings = true
        } else if statusCode == 404 || status == "NOT_FOUND" || (lower.contains("model") && lower.contains("not found")) {
            friendly = Copy.modelMissing(model, language)
            opensSettings = true
        } else if isBilling(lower) {
            friendly = Copy.text(.freeLimitBilling, language)
            opensSettings = true
        } else if isFreeLimit(statusCode: statusCode, status: status, lower: lower) {
            friendly = Copy.text(.freeLimit, language)
            opensSettings = true
        } else {
            friendly = Copy.text(.genericError, language)
        }

        return GeminiFailure(
            text: Copy.withGoogle(friendly, google: message, language: language),
            opensAppSettings: opensSettings,
            retryWithoutThinking: retryThinking
        )
    }

    private static func isFreeLimit(statusCode: Int, status: String, lower: String) -> Bool {
        statusCode == 429
            || status == "RESOURCE_EXHAUSTED"
            || lower.contains("quota")
            || lower.contains("rate limit")
            || lower.contains("resource_exhausted")
            || lower.contains("too many requests")
            || lower.contains("free_tier")
    }

    private static func isBilling(_ lower: String) -> Bool {
        lower.contains("billing")
            || lower.contains("prepayment")
            || lower.contains("not eligible")
            || lower.contains("enable billing")
    }

    private static func networkText(_ error: URLError, language: AppLanguage) -> String {
        switch error.code {
        case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .cannotFindHost, .cannotConnectToHost, .timedOut:
            return Copy.text(.network, language)
        default:
            return Copy.withGoogle(Copy.text(.network, language), google: error.localizedDescription, language: language)
        }
    }

    private static func redact(_ text: String, key: String) -> String {
        guard !key.isEmpty else { return text }
        return text.replacingOccurrences(of: key, with: "••••")
    }

    private static func snippet(_ data: Data, hiding key: String) -> String {
        let text = String(data: data, encoding: .utf8) ?? ""
        return redact(text, key: key)
    }
}
