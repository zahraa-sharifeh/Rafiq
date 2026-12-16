import Foundation

@MainActor
enum ToolCatalog {
    private static let mutations: Set<String> = [
        "create_calendar_event", "update_calendar_event", "delete_calendar_event",
        "create_reminder", "update_reminder", "delete_reminder",
        "create_note", "update_note", "delete_note"
    ]

    static func isMutation(_ name: String) -> Bool {
        mutations.contains(name)
    }

    static func declarations() -> [[String: Any]] {
        [
            decl("list_calendar_events", "List events on the user's calendars. Maximum range is 31 days. Defaults to today and the next 7 days.", [
                field("start", "string", "Optional range start, local time yyyy-MM-dd'T'HH:mm:ss."),
                field("end", "string", "Optional range end, local time yyyy-MM-dd'T'HH:mm:ss.")
            ], []),
            decl("create_calendar_event", "Create one non-repeating calendar event. The phone asks the user to confirm before saving.", [
                field("title", "string", "Event title."),
                field("start", "string", "Local start, yyyy-MM-dd'T'HH:mm:ss, with a time."),
                field("end", "string", "Local end, yyyy-MM-dd'T'HH:mm:ss, after start."),
                field("location", "string", "Optional place."),
                field("notes", "string", "Optional notes.")
            ], ["title", "start", "end"]),
            decl("update_calendar_event", "Change one calendar event. The phone asks the user to confirm first.", [
                field("id", "string", "Event id from list_calendar_events."),
                field("title", "string", "Optional new title."),
                field("start", "string", "Optional new local start, yyyy-MM-dd'T'HH:mm:ss."),
                field("end", "string", "Optional new local end, yyyy-MM-dd'T'HH:mm:ss."),
                field("location", "string", "Optional new place."),
                field("notes", "string", "Optional new notes.")
            ], ["id"]),
            decl("delete_calendar_event", "Delete one calendar event. The phone asks the user to confirm first.", [
                field("id", "string", "Event id from list_calendar_events.")
            ], ["id"]),
            decl("list_reminders", "List reminders. Completed ones are hidden unless include_completed is true.", [
                field("include_completed", "boolean", "When true, include completed reminders.")
            ], []),
            decl("create_reminder", "Create a reminder. The phone asks the user to confirm first. A due time also sets an alert.", [
                field("title", "string", "Reminder title."),
                field("due", "string", "Optional local due time, yyyy-MM-dd or yyyy-MM-dd'T'HH:mm:ss."),
                field("notes", "string", "Optional notes.")
            ], ["title"]),
            decl("update_reminder", "Change a reminder or mark it done. The phone asks the user to confirm first.", [
                field("id", "string", "Reminder id from list_reminders."),
                field("title", "string", "Optional new title."),
                field("due", "string", "Optional new local due time."),
                field("notes", "string", "Optional new notes."),
                field("completed", "boolean", "Optional done state.")
            ], ["id"]),
            decl("delete_reminder", "Delete a reminder. The phone asks the user to confirm first.", [
                field("id", "string", "Reminder id from list_reminders.")
            ], ["id"]),
            decl("search_contacts", "Search contacts by name. Returns at most 5 names with phones and emails. Use only when the user asks about a person.", [
                field("query", "string", "Name to search for.")
            ], ["query"]),
            decl("get_current_location", "Get the iPhone's current location. Use only when the user asks where they are or for a place near them.", [], []),
            decl("list_notes", "List notes saved inside Rafiq, newest first.", [], []),
            decl("search_notes", "Search notes saved inside Rafiq by words in the title or body.", [
                field("query", "string", "Words to look for.")
            ], ["query"]),
            decl("create_note", "Save a new note inside Rafiq. The phone asks the user to confirm first.", [
                field("title", "string", "Note title."),
                field("body", "string", "Note text.")
            ], ["title", "body"]),
            decl("update_note", "Change a note saved inside Rafiq. The phone asks the user to confirm first.", [
                field("id", "string", "Note id from list_notes or search_notes."),
                field("title", "string", "Optional new title."),
                field("body", "string", "Optional new body.")
            ], ["id"]),
            decl("delete_note", "Delete a note saved inside Rafiq. The phone asks the user to confirm first.", [
                field("id", "string", "Note id from list_notes or search_notes.")
            ], ["id"])
        ]
    }

    static func summary(_ name: String, _ args: [String: Any], _ language: AppLanguage) -> String? {
        switch name {
        case "create_calendar_event", "update_calendar_event", "delete_calendar_event":
            return CalendarTool.shared.summary(args, name: name, language: language)
        case "create_reminder", "update_reminder", "delete_reminder":
            return RemindersTool.shared.summary(args, name: name, language: language)
        case "create_note", "update_note", "delete_note":
            return NotesTool.summary(name, args, language)
        default:
            return nil
        }
    }

    static func perform(_ name: String, _ args: [String: Any], _ language: AppLanguage) async -> ToolOutcome {
        switch name {
        case "list_calendar_events", "create_calendar_event", "update_calendar_event", "delete_calendar_event":
            return await CalendarTool.shared.perform(name, args, language)
        case "list_reminders", "create_reminder", "update_reminder", "delete_reminder":
            return await RemindersTool.shared.perform(name, args, language)
        case "search_contacts":
            return await ContactsTool.shared.search(args, language: language)
        case "get_current_location":
            return await LocationTool.shared.current(language: language)
        case "list_notes", "search_notes", "create_note", "update_note", "delete_note":
            return NotesTool.perform(name, args, language)
        default:
            return .silent("unknown_tool", "There is no tool named \(name).")
        }
    }

    static func status(for name: String, writing: Bool, language: AppLanguage) -> String {
        switch name {
        case "list_calendar_events", "create_calendar_event", "update_calendar_event", "delete_calendar_event":
            return Copy.text(writing ? .toolCalendarWrite : .toolCalendarRead, language)
        case "list_reminders", "create_reminder", "update_reminder", "delete_reminder":
            return Copy.text(writing ? .toolRemindersWrite : .toolRemindersRead, language)
        case "search_contacts":
            return Copy.text(.toolContacts, language)
        case "get_current_location":
            return Copy.text(.toolLocation, language)
        default:
            return Copy.text(writing ? .toolNotesWrite : .toolNotesRead, language)
        }
    }

    private static func field(_ name: String, _ type: String, _ description: String) -> (String, [String: Any]) {
        (name, ["type": type, "description": description])
    }

    private static func decl(
        _ name: String,
        _ description: String,
        _ fields: [(String, [String: Any])],
        _ required: [String]
    ) -> [String: Any] {
        var properties: [String: Any] = [:]
        for field in fields {
            properties[field.0] = field.1
        }
        var parameters: [String: Any] = ["type": "object", "properties": properties]
        if !required.isEmpty {
            parameters["required"] = required
        }
        return ["name": name, "description": description, "parameters": parameters]
    }
}
