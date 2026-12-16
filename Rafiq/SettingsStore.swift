import Foundation

enum KeyNotice {
    case saved
    case kept
    case empty
    case failed
    case removed
}

final class SettingsStore: ObservableObject {
    @Published var language: AppLanguage {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: Keys.language) }
    }

    @Published var modelName: String {
        didSet { UserDefaults.standard.set(modelName, forKey: Keys.model) }
    }

    @Published var speakReplies: Bool {
        didSet { UserDefaults.standard.set(speakReplies, forKey: Keys.speak) }
    }

    @Published private(set) var hasAPIKey: Bool

    var resolvedModel: String {
        let trimmed = modelName.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return GeminiConfig.defaultModel }
        return trimmed
    }

    init() {
        let defaults = UserDefaults.standard
        if let stored = defaults.string(forKey: Keys.language), let language = AppLanguage(rawValue: stored) {
            self.language = language
        } else {
            language = .english
        }
        let storedModel = defaults.string(forKey: Keys.model)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        modelName = storedModel.isEmpty ? GeminiConfig.defaultModel : storedModel
        if defaults.object(forKey: Keys.speak) == nil {
            speakReplies = true
        } else {
            speakReplies = defaults.bool(forKey: Keys.speak)
        }
        hasAPIKey = KeychainStore.load() != nil
    }

    func apiKey() -> String? {
        KeychainStore.load()
    }

    func saveKey(_ raw: String) -> KeyNotice {
        let cleaned = raw.components(separatedBy: .whitespacesAndNewlines).joined()
        if cleaned.isEmpty {
            return hasAPIKey ? .kept : .empty
        }
        guard KeychainStore.save(cleaned) else {
            hasAPIKey = KeychainStore.load() != nil
            return .failed
        }
        hasAPIKey = true
        return .saved
    }

    func removeKey() {
        KeychainStore.delete()
        hasAPIKey = false
    }

    private enum Keys {
        static let language = "rafiq.language"
        static let model = "rafiq.model"
        static let speak = "rafiq.speakReplies"
    }
}
