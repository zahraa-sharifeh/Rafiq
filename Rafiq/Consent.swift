import Foundation

enum Consent {
    /// Exact short replies only, so a longer sentence is not treated as a yes.
    static func interpret(_ raw: String) -> Bool? {
        let trimmed = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: .punctuationCharacters)
            .lowercased()
        let yes: Set<String> = [
            "yes", "yeah", "yep", "ok", "okay", "confirm", "sure", "do it", "go ahead",
            "نعم", "اي", "ايوه", "أيوه", "تمام", "موافق", "أكيد", "اكيد", "اوكي", "أوكي", "حاضر"
        ]
        let no: Set<String> = [
            "no", "nope", "cancel", "stop", "don't", "dont",
            "لا", "لأ", "لاء", "إلغاء", "الغاء", "وقف", "توقف"
        ]
        if yes.contains(trimmed) { return true }
        if no.contains(trimmed) { return false }
        return nil
    }
}
