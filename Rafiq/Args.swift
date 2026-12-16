import Foundation

enum Args {
    static func string(_ args: [String: Any], _ key: String) -> String? {
        guard let value = args[key] else { return nil }
        if let string = value as? String {
            let trimmed = string.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
        if value is Bool { return nil }
        if let number = value as? NSNumber {
            return number.stringValue
        }
        return nil
    }

    static func bool(_ args: [String: Any], _ key: String) -> Bool? {
        guard let value = args[key] else { return nil }
        if let bool = value as? Bool { return bool }
        if let string = value as? String {
            switch string.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
            case "true", "yes":
                return true
            case "false", "no":
                return false
            default:
                return nil
            }
        }
        return nil
    }
}
