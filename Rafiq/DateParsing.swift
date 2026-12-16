import Foundation

enum DateParsing {
    static func parse(_ raw: String) -> Date? {
        let value = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if value.isEmpty { return nil }

        let iso = ISO8601DateFormatter()
        iso.timeZone = TimeZone.current
        let optionSets: [ISO8601DateFormatter.Options] = [
            [.withInternetDateTime, .withFractionalSeconds],
            [.withInternetDateTime],
            [.withFullDate]
        ]
        for options in optionSets {
            iso.formatOptions = options
            if let date = iso.date(from: value) { return date }
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        for format in ["yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd'T'HH:mm", "yyyy-MM-dd HH:mm", "yyyy-MM-dd"] {
            formatter.dateFormat = format
            if let date = formatter.date(from: value) { return date }
        }
        return nil
    }

    static func hasTime(_ raw: String) -> Bool {
        raw.contains("T") || raw.contains(":")
    }

    static func format(_ date: Date, language: AppLanguage, time: Bool) -> String {
        let formatter = DateFormatter()
        formatter.locale = language.locale
        formatter.timeZone = TimeZone.current
        formatter.dateStyle = .medium
        formatter.timeStyle = time ? .short : .none
        return formatter.string(from: date)
    }

    static func formatRange(start: Date, end: Date, language: AppLanguage) -> String {
        let sameDay = Calendar.current.isDate(start, inSameDayAs: end)
        if sameDay {
            let day = format(start, language: language, time: false)
            let clock = DateFormatter()
            clock.locale = language.locale
            clock.timeZone = TimeZone.current
            clock.dateStyle = .none
            clock.timeStyle = .short
            return Copy.pick(
                language,
                en: "on \(day), \(clock.string(from: start)) – \(clock.string(from: end))",
                ar: "في \(day)، \(clock.string(from: start)) – \(clock.string(from: end))"
            )
        }
        return Copy.pick(
            language,
            en: "from \(format(start, language: language, time: true)) to \(format(end, language: language, time: true))",
            ar: "من \(format(start, language: language, time: true)) إلى \(format(end, language: language, time: true))"
        )
    }

    static func isoLocal(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return formatter.string(from: date)
    }
}
