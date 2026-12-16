import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case arabic = "ar"

    var id: String { rawValue }

    var locale: Locale {
        Locale(identifier: self == .english ? "en_US" : "ar")
    }

    var speechCode: String {
        self == .english ? "en-US" : "ar-SA"
    }

    var layoutDirection: LayoutDirection {
        self == .arabic ? .rightToLeft : .leftToRight
    }

    var title: String {
        self == .english ? "English" : "العربية"
    }
}

enum GeminiConfig {
    static let defaultModel = "gemini-3.8-flash"

    static func isValidModel(_ name: String) -> Bool {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 80 else { return false }
        let allowed = CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789._-")
        return trimmed.unicodeScalars.allSatisfy { allowed.contains($0) }
    }
}

enum SettingsLink: String, Codable {
    case none
    case app
    case system
}

struct ChatMessage: Identifiable, Codable, Equatable {
    enum Role: String, Codable {
        case user
        case assistant
        case error
    }

    var id: UUID
    var role: Role
    var text: String
    var settingsLink: SettingsLink

    init(role: Role, text: String, settingsLink: SettingsLink = .none) {
        id = UUID()
        self.role = role
        self.text = text
        self.settingsLink = settingsLink
    }
}

struct PendingPrompt: Identifiable {
    let id = UUID()
    let index: Int
    let summary: String
}

struct ToolOutcome {
    var result: [String: Any]
    var localMessage: String?
    var settingsLink: SettingsLink

    static func success(_ fields: [String: Any], local: String? = nil) -> ToolOutcome {
        var result = fields
        result["ok"] = true
        return ToolOutcome(result: result, localMessage: local, settingsLink: .none)
    }

    static func failure(_ code: String, _ message: String, link: SettingsLink = .none) -> ToolOutcome {
        ToolOutcome(
            result: ["ok": false, "error_code": code, "message": message],
            localMessage: message,
            settingsLink: link
        )
    }

    /// A failure the model should fix, without a second bubble on screen.
    static func silent(_ code: String, _ message: String) -> ToolOutcome {
        ToolOutcome(
            result: ["ok": false, "error_code": code, "message": message],
            localMessage: nil,
            settingsLink: .none
        )
    }
}

struct PendingCall {
    var name: String
    var args: [String: Any]
    var id: String?
    var result: [String: Any]?
    var localMessage: String?
    var settingsLink: SettingsLink = .none
}
