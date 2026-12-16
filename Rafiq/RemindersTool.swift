import EventKit
import Foundation

@MainActor
final class RemindersTool {
    static let shared = RemindersTool()
    private let store = EKEventStore()

    func summary(_ args: [String: Any], name: String, language: AppLanguage) -> String? {
        switch name {
        case "create_reminder":
            guard let title = Args.string(args, "title") else { return nil }
            if let due = Args.string(args, "due") {
                guard let date = DateParsing.parse(due) else { return nil }
                let when = DateParsing.format(date, language: language, time: DateParsing.hasTime(due))
                return Copy.pick(language, en: "Create a reminder “\(title)” for \(when)?", ar: "إنشاء تذكير «\(title)» في \(when)؟")
            }
            return Copy.pick(language, en: "Create a reminder “\(title)”?", ar: "إنشاء تذكير «\(title)»؟")
        case "update_reminder":
            guard let id = Args.string(args, "id"), hasChange(args) else { return nil }
            let title = lookupTitle(id) ?? Copy.pick(language, en: "this reminder", ar: "هذا التذكير")
            if let completed = Args.bool(args, "completed"), Args.string(args, "title") == nil, Args.string(args, "due") == nil, Args.string(args, "notes") == nil {
                if completed {
                    return Copy.pick(language, en: "Mark “\(title)” as done?", ar: "تعليم «\(title)» كمنجز؟")
                }
                return Copy.pick(language, en: "Mark “\(title)” as not done?", ar: "إلغاء تعليم «\(title)» كمنجز؟")
            }
            return Copy.pick(language, en: "Update the reminder “\(title)”?", ar: "تعديل التذكير «\(title)»؟")
        case "delete_reminder":
            guard let id = Args.string(args, "id") else { return nil }
            let title = lookupTitle(id) ?? Copy.pick(language, en: "this reminder", ar: "هذا التذكير")
            return Copy.pick(language, en: "Delete the reminder “\(title)”?", ar: "حذف التذكير «\(title)»؟")
        default:
            return nil
        }
    }

    func perform(_ name: String, _ args: [String: Any], _ language: AppLanguage) async -> ToolOutcome {
        guard await access() else {
            return .failure("permission_denied", Self.deniedMessage(language), link: .system)
        }
        switch name {
        case "list_reminders":
            return await list(args, language)
        case "create_reminder":
            return create(args, language)
        case "update_reminder":
            return update(args, language)
        case "delete_reminder":
            return delete(args, language)
        default:
            return .silent("unknown_tool", "Unknown reminders tool.")
        }
    }

    private func list(_ args: [String: Any], _ language: AppLanguage) async -> ToolOutcome {
        let includeCompleted = Args.bool(args, "include_completed") ?? false
        let reminders = await fetch().filter { includeCompleted || !$0.isCompleted }
        let sorted = reminders.sorted { left, right in
            switch (left.due, right.due) {
            case let (lhs?, rhs?):
                return lhs < rhs
            case (nil, _?):
                return false
            case (_?, nil):
                return true
            case (nil, nil):
                return left.title.localizedCaseInsensitiveCompare(right.title) == .orderedAscending
            }
        }
        let shown = sorted.prefix(20).map { item -> [String: Any] in
            var row: [String: Any] = [
                "id": item.id,
                "title": item.title,
                "completed": item.completed
            ]
            if let due = item.due { row["due"] = DateParsing.isoLocal(due) }
            if let notes = item.notes { row["notes"] = notes }
            return row
        }
        var fields: [String: Any] = ["reminders": shown, "timezone": TimeZone.current.identifier]
        if sorted.count > 20 { fields["truncated"] = true }
        return .success(fields)
    }

    private func create(_ args: [String: Any], _ language: AppLanguage) -> ToolOutcome {
        guard let title = Args.string(args, "title") else {
            return .silent("bad_args", "Provide a title.")
        }
        guard let calendar = store.defaultCalendarForNewReminders() else {
            return .failure("no_list", Self.noListMessage(language))
        }
        let reminder = EKReminder(eventStore: store)
        reminder.calendar = calendar
        reminder.title = title
        reminder.notes = Args.string(args, "notes")
        var dueText = ""
        if let raw = Args.string(args, "due") {
            guard let date = DateParsing.parse(raw) else {
                return .silent("bad_date", "The due date was not understood. Use yyyy-MM-dd'T'HH:mm:ss in local time.")
            }
            let includeTime = DateParsing.hasTime(raw)
            reminder.dueDateComponents = components(from: date, includeTime: includeTime)
            if includeTime {
                reminder.addAlarm(EKAlarm(absoluteDate: date))
            }
            dueText = " " + DateParsing.format(date, language: language, time: includeTime)
        }
        do {
            try store.save(reminder, commit: true)
            let message = Copy.pick(language, en: "Saved the reminder “\(title)”\(dueText).", ar: "حُفظ التذكير «\(title)»\(dueText).")
            return .success(["id": reminder.calendarItemIdentifier, "title": title], local: message)
        } catch {
            return .failure("save_failed", Self.saveFailed(language))
        }
    }

    private func update(_ args: [String: Any], _ language: AppLanguage) -> ToolOutcome {
        guard let id = Args.string(args, "id"),
              let reminder = store.calendarItem(withIdentifier: id) as? EKReminder else {
            return .failure("not_found", Self.notFound(language))
        }
        guard hasChange(args) else {
            return .silent("bad_args", "Provide a new title, due date, notes, or completed value.")
        }
        if let title = Args.string(args, "title") { reminder.title = title }
        if let notes = Args.string(args, "notes") { reminder.notes = notes }
        if let raw = Args.string(args, "due") {
            guard let date = DateParsing.parse(raw) else {
                return .silent("bad_date", "The due date was not understood. Use yyyy-MM-dd'T'HH:mm:ss in local time.")
            }
            let includeTime = DateParsing.hasTime(raw)
            reminder.dueDateComponents = components(from: date, includeTime: includeTime)
            if includeTime {
                reminder.alarms?.forEach { reminder.removeAlarm($0) }
                reminder.addAlarm(EKAlarm(absoluteDate: date))
            }
        }
        if let completed = Args.bool(args, "completed") {
            reminder.isCompleted = completed
        }
        do {
            try store.save(reminder, commit: true)
            let title = reminder.title ?? ""
            let message = Copy.pick(language, en: "Updated the reminder “\(title)”.", ar: "عُدّل التذكير «\(title)».")
            return .success(["id": reminder.calendarItemIdentifier, "title": title], local: message)
        } catch {
            return .failure("save_failed", Self.saveFailed(language))
        }
    }

    private func delete(_ args: [String: Any], _ language: AppLanguage) -> ToolOutcome {
        guard let id = Args.string(args, "id"),
              let reminder = store.calendarItem(withIdentifier: id) as? EKReminder else {
            return .failure("not_found", Self.notFound(language))
        }
        let title = reminder.title ?? ""
        do {
            try store.remove(reminder, commit: true)
            let message = Copy.pick(language, en: "Deleted the reminder “\(title)”.", ar: "حُذف التذكير «\(title)».")
            return .success(["id": id], local: message)
        } catch {
            return .failure("save_failed", Self.saveFailed(language))
        }
    }

    private func fetch() async -> [PlainReminder] {
        let predicate = store.predicateForReminders(in: nil)
        return await withCheckedContinuation { continuation in
            store.fetchReminders(matching: predicate) { reminders in
                let plain = (reminders ?? []).map(PlainReminder.init)
                continuation.resume(returning: plain)
            }
        }
    }

    private func access() async -> Bool {
        switch EKEventStore.authorizationStatus(for: .reminder) {
        case .authorized:
            return true
        case .notDetermined:
            return await withCheckedContinuation { continuation in
                store.requestAccess(to: .reminder) { granted, _ in
                    continuation.resume(returning: granted)
                }
            }
        default:
            return false
        }
    }

    private func lookupTitle(_ id: String) -> String? {
        guard case .authorized = EKEventStore.authorizationStatus(for: .reminder) else { return nil }
        return (store.calendarItem(withIdentifier: id) as? EKReminder)?.title
    }

    private func hasChange(_ args: [String: Any]) -> Bool {
        Args.string(args, "title") != nil
            || Args.string(args, "due") != nil
            || Args.string(args, "notes") != nil
            || Args.bool(args, "completed") != nil
    }

    private func components(from date: Date, includeTime: Bool) -> DateComponents {
        var calendar = Calendar.current
        calendar.timeZone = TimeZone.current
        let fields: Set<Calendar.Component> = includeTime ? [.year, .month, .day, .hour, .minute] : [.year, .month, .day]
        var parts = calendar.dateComponents(fields, from: date)
        parts.calendar = calendar
        parts.timeZone = TimeZone.current
        return parts
    }

    private static func deniedMessage(_ language: AppLanguage) -> String {
        Copy.pick(
            language,
            en: "Reminders access is off. Open iPhone Settings, tap Privacy & Security, tap Reminders, and turn on Rafiq.",
            ar: "الوصول إلى التذكيرات مغلق. افتح إعدادات الآيفون، ثم الخصوصية والأمان، ثم التذكيرات، وفعّل رفيق."
        )
    }

    private static func noListMessage(_ language: AppLanguage) -> String {
        Copy.pick(
            language,
            en: "This iPhone has no reminder list. Open the Reminders app and add a list first.",
            ar: "لا توجد قائمة تذكيرات على هذا الآيفون. افتح تطبيق التذكيرات وأضف قائمة أولاً."
        )
    }

    private static func notFound(_ language: AppLanguage) -> String {
        Copy.pick(language, en: "I couldn't find that reminder.", ar: "لم أجد ذلك التذكير.")
    }

    private static func saveFailed(_ language: AppLanguage) -> String {
        Copy.pick(language, en: "Reminders didn't accept that change.", ar: "لم تقبل التذكيرات هذا التعديل.")
    }
}

private struct PlainReminder {
    var id: String
    var title: String
    var completed: Bool
    var due: Date?
    var notes: String?

    init(_ reminder: EKReminder) {
        id = reminder.calendarItemIdentifier
        title = reminder.title ?? ""
        completed = reminder.isCompleted
        notes = reminder.notes.flatMap { value in
            let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }
            return String(trimmed.prefix(160))
        }
        if var components = reminder.dueDateComponents {
            if components.calendar == nil { components.calendar = Calendar.current }
            due = components.date
        }
    }
}
