import EventKit
import Foundation

@MainActor
final class CalendarTool {
    static let shared = CalendarTool()
    private let store = EKEventStore()

    func summary(_ args: [String: Any], name: String, language: AppLanguage) -> String? {
        switch name {
        case "create_calendar_event":
            guard let title = Args.string(args, "title"),
                  let startRaw = Args.string(args, "start"),
                  let endRaw = Args.string(args, "end"),
                  let start = DateParsing.parse(startRaw),
                  let end = DateParsing.parse(endRaw),
                  end > start,
                  DateParsing.hasTime(startRaw),
                  DateParsing.hasTime(endRaw) else { return nil }
            let when = DateParsing.formatRange(start: start, end: end, language: language)
            if let place = Args.string(args, "location") {
                return Copy.pick(language, en: "Create a calendar event “\(title)” \(when), at \(place)?", ar: "إنشاء حدث «\(title)» \(when) في \(place)؟")
            }
            return Copy.pick(language, en: "Create a calendar event “\(title)” \(when)?", ar: "إنشاء حدث في التقويم «\(title)» \(when)؟")
        case "update_calendar_event":
            guard let id = Args.string(args, "id") else { return nil }
            guard hasChange(args) else { return nil }
            let title = lookupTitle(id) ?? Copy.pick(language, en: "this event", ar: "هذا الحدث")
            return Copy.pick(language, en: "Update the calendar event “\(title)”?", ar: "تعديل حدث التقويم «\(title)»؟")
        case "delete_calendar_event":
            guard let id = Args.string(args, "id") else { return nil }
            let title = lookupTitle(id) ?? Copy.pick(language, en: "this event", ar: "هذا الحدث")
            return Copy.pick(language, en: "Delete the calendar event “\(title)”?", ar: "حذف حدث التقويم «\(title)»؟")
        default:
            return nil
        }
    }

    func perform(_ name: String, _ args: [String: Any], _ language: AppLanguage) async -> ToolOutcome {
        guard await access() else {
            return .failure("permission_denied", Self.deniedMessage(language), link: .system)
        }
        switch name {
        case "list_calendar_events":
            return list(args, language)
        case "create_calendar_event":
            return create(args, language)
        case "update_calendar_event":
            return update(args, language)
        case "delete_calendar_event":
            return delete(args, language)
        default:
            return .silent("unknown_tool", "Unknown calendar tool.")
        }
    }

    private func list(_ args: [String: Any], _ language: AppLanguage) -> ToolOutcome {
        let calendar = Calendar.current
        let defaultStart = calendar.startOfDay(for: Date())
        let defaultEnd = calendar.date(byAdding: .day, value: 8, to: defaultStart) ?? defaultStart
        var start = defaultStart
        var end = defaultEnd
        if let raw = Args.string(args, "start") {
            guard let parsed = DateParsing.parse(raw) else {
                return .silent("bad_date", "The start date was not understood. Use yyyy-MM-dd'T'HH:mm:ss in the phone's local time.")
            }
            start = parsed
        }
        if let raw = Args.string(args, "end") {
            guard let parsed = DateParsing.parse(raw) else {
                return .silent("bad_date", "The end date was not understood. Use yyyy-MM-dd'T'HH:mm:ss in the phone's local time.")
            }
            end = parsed
        }
        guard end > start else {
            return .silent("bad_date", "The end must be after the start.")
        }
        var clamped = false
        if let limit = calendar.date(byAdding: .day, value: 31, to: start), end > limit {
            end = limit
            clamped = true
        }
        let predicate = store.predicateForEvents(withStart: start, end: end, calendars: nil)
        let events = store.events(matching: predicate).sorted { $0.startDate < $1.startDate }
        let shown = events.prefix(15).map { event -> [String: Any] in
            var item: [String: Any] = [
                "id": eventID(event),
                "title": event.title ?? "",
                "start": DateParsing.isoLocal(event.startDate),
                "end": DateParsing.isoLocal(event.endDate),
                "all_day": event.isAllDay,
                "calendar": event.calendar?.title ?? ""
            ]
            if let place = event.location, !place.isEmpty { item["location"] = place }
            if let notes = event.notes, !notes.isEmpty { item["notes"] = String(notes.prefix(160)) }
            return item
        }
        var fields: [String: Any] = [
            "timezone": TimeZone.current.identifier,
            "events": shown
        ]
        if events.count > 15 || clamped { fields["truncated"] = true }
        return .success(fields)
    }

    private func create(_ args: [String: Any], _ language: AppLanguage) -> ToolOutcome {
        guard let title = Args.string(args, "title"),
              let startRaw = Args.string(args, "start"),
              let endRaw = Args.string(args, "end"),
              let start = DateParsing.parse(startRaw),
              let end = DateParsing.parse(endRaw),
              end > start,
              DateParsing.hasTime(startRaw),
              DateParsing.hasTime(endRaw) else {
            return .silent("bad_args", "Provide a title, a start, and a later end, both with a time, as yyyy-MM-dd'T'HH:mm:ss.")
        }
        guard let calendar = store.defaultCalendarForNewEvents else {
            return .failure("no_calendar", Self.noCalendarMessage(language))
        }
        let event = EKEvent(eventStore: store)
        event.calendar = calendar
        event.title = title
        event.startDate = start
        event.endDate = end
        event.location = Args.string(args, "location")
        event.notes = Args.string(args, "notes")
        do {
            try store.save(event, span: .thisEvent)
            let when = DateParsing.formatRange(start: start, end: end, language: language)
            let message = Copy.pick(language, en: "Saved “\(title)” \(when).", ar: "حُفظ «\(title)» \(when).")
            return .success(["id": eventID(event), "title": title], local: message)
        } catch {
            return .failure("save_failed", Self.saveFailed(language))
        }
    }

    private func update(_ args: [String: Any], _ language: AppLanguage) -> ToolOutcome {
        guard let id = Args.string(args, "id"), let event = store.event(withIdentifier: id) else {
            return .failure("not_found", Self.notFound(language))
        }
        guard hasChange(args) else {
            return .silent("bad_args", "Provide at least one of title, start, end, location, or notes.")
        }
        if let title = Args.string(args, "title") { event.title = title }
        if let raw = Args.string(args, "start") {
            guard let date = DateParsing.parse(raw), DateParsing.hasTime(raw) else {
                return .silent("bad_date", "The new start needs a local time in the form yyyy-MM-dd'T'HH:mm:ss.")
            }
            event.startDate = date
        }
        if let raw = Args.string(args, "end") {
            guard let date = DateParsing.parse(raw), DateParsing.hasTime(raw) else {
                return .silent("bad_date", "The new end needs a local time in the form yyyy-MM-dd'T'HH:mm:ss.")
            }
            event.endDate = date
        }
        guard event.endDate > event.startDate else {
            return .silent("bad_date", "The end must be after the start.")
        }
        if let place = Args.string(args, "location") { event.location = place }
        if let notes = Args.string(args, "notes") { event.notes = notes }
        do {
            try store.save(event, span: .thisEvent)
            let title = event.title ?? ""
            let message = Copy.pick(language, en: "Updated “\(title)”.", ar: "عُدّل «\(title)».")
            let saved = eventID(event)
            return .success(["id": saved.isEmpty ? id : saved, "title": title], local: message)
        } catch {
            return .failure("save_failed", Self.saveFailed(language))
        }
    }

    private func delete(_ args: [String: Any], _ language: AppLanguage) -> ToolOutcome {
        guard let id = Args.string(args, "id"), let event = store.event(withIdentifier: id) else {
            return .failure("not_found", Self.notFound(language))
        }
        let title = event.title ?? ""
        do {
            try store.remove(event, span: .thisEvent, commit: true)
            let message = Copy.pick(language, en: "Deleted “\(title)” from the calendar.", ar: "حُذف «\(title)» من التقويم.")
            return .success(["id": id], local: message)
        } catch {
            return .failure("save_failed", Self.saveFailed(language))
        }
    }

    private func access() async -> Bool {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .authorized:
            return true
        case .notDetermined:
            return await withCheckedContinuation { continuation in
                store.requestAccess(to: .event) { granted, _ in
                    continuation.resume(returning: granted)
                }
            }
        default:
            return false
        }
    }

    private func lookupTitle(_ id: String) -> String? {
        guard case .authorized = EKEventStore.authorizationStatus(for: .event) else { return nil }
        return store.event(withIdentifier: id)?.title
    }

    private func eventID(_ event: EKEvent) -> String {
        let identifier: String? = event.eventIdentifier
        return identifier ?? ""
    }

    private func hasChange(_ args: [String: Any]) -> Bool {
        Args.string(args, "title") != nil
            || Args.string(args, "start") != nil
            || Args.string(args, "end") != nil
            || Args.string(args, "location") != nil
            || Args.string(args, "notes") != nil
    }

    private static func deniedMessage(_ language: AppLanguage) -> String {
        Copy.pick(
            language,
            en: "Calendar access is off. Open iPhone Settings, tap Privacy & Security, tap Calendars, and turn on Rafiq.",
            ar: "الوصول إلى التقويم مغلق. افتح إعدادات الآيفون، ثم الخصوصية والأمان، ثم التقويمات، وفعّل رفيق."
        )
    }

    private static func noCalendarMessage(_ language: AppLanguage) -> String {
        Copy.pick(
            language,
            en: "This iPhone has no calendar to save into. Open the Calendar app and add a calendar first.",
            ar: "لا يوجد تقويم على هذا الآيفون للحفظ فيه. افتح تطبيق التقويم وأضف تقويماً أولاً."
        )
    }

    private static func notFound(_ language: AppLanguage) -> String {
        Copy.pick(language, en: "I couldn't find that calendar event.", ar: "لم أجد حدث التقويم هذا.")
    }

    private static func saveFailed(_ language: AppLanguage) -> String {
        Copy.pick(language, en: "The calendar didn't accept that change.", ar: "لم يقبل التقويم هذا التعديل.")
    }
}
