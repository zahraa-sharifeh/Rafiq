import Foundation

struct Note: Codable, Identifiable, Equatable {
    var id: UUID
    var title: String
    var body: String
    var updatedAt: Date
}

/// Notes live in a file on this iPhone. They are not sent anywhere until you ask about them.
final class NotesStore {
    static let shared = NotesStore()

    private let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }()

    private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    func list() throws -> [Note] {
        guard let url = AppFiles.file("rafiq-notes.json") else {
            throw CocoaError(.fileReadNoSuchFile)
        }
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        let data = try Data(contentsOf: url)
        return try decoder.decode([Note].self, from: data)
    }

    func replace(_ notes: [Note]) throws {
        guard let url = AppFiles.file("rafiq-notes.json") else {
            throw CocoaError(.fileWriteUnknown)
        }
        let data = try encoder.encode(notes)
        try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}

enum NotesTool {
    static func summary(_ name: String, _ args: [String: Any], _ language: AppLanguage) -> String? {
        switch name {
        case "create_note":
            guard let title = Args.string(args, "title"), let body = Args.string(args, "body") else { return nil }
            let preview = preview(body)
            return Copy.pick(
                language,
                en: "Save a note “\(title)”? \(preview)",
                ar: "حفظ ملاحظة «\(title)»؟ \(preview)"
            )
        case "update_note":
            guard let id = Args.string(args, "id"), let note = find(id) else { return nil }
            guard Args.string(args, "title") != nil || Args.string(args, "body") != nil else { return nil }
            return Copy.pick(
                language,
                en: "Update the note “\(note.title)”?",
                ar: "تعديل الملاحظة «\(note.title)»؟"
            )
        case "delete_note":
            guard let id = Args.string(args, "id"), let note = find(id) else { return nil }
            return Copy.pick(
                language,
                en: "Delete the note “\(note.title)”? This can't be undone.",
                ar: "حذف الملاحظة «\(note.title)»؟ لا يمكن التراجع عن ذلك."
            )
        default:
            return nil
        }
    }

    static func perform(_ name: String, _ args: [String: Any], _ language: AppLanguage) -> ToolOutcome {
        switch name {
        case "list_notes":
            return read(query: nil, language: language)
        case "search_notes":
            guard let query = Args.string(args, "query") else {
                return .silent("bad_args", "Provide a query string.")
            }
            return read(query: query, language: language)
        case "create_note":
            guard let title = Args.string(args, "title"), let body = Args.string(args, "body") else {
                return .silent("bad_args", "Provide a title and a body.")
            }
            return mutate(language) { notes in
                let note = Note(id: UUID(), title: title, body: body, updatedAt: Date())
                notes.insert(note, at: 0)
                let message = Copy.pick(language, en: "Saved the note “\(title)”.", ar: "حُفظت الملاحظة «\(title)».")
                return .success(["id": note.id.uuidString, "title": title], local: message)
            }
        case "update_note":
            guard let id = Args.string(args, "id"), find(id) != nil else {
                return missing(language)
            }
            let title = Args.string(args, "title")
            let body = Args.string(args, "body")
            guard title != nil || body != nil else {
                return .silent("bad_args", "Provide a new title, a new body, or both.")
            }
            return mutate(language) { notes in
                guard let index = notes.firstIndex(where: { $0.id.uuidString == id }) else { return missing(language) }
                if let title = title { notes[index].title = title }
                if let body = body { notes[index].body = body }
                notes[index].updatedAt = Date()
                let message = Copy.pick(language, en: "Updated the note “\(notes[index].title)”.", ar: "عُدّلت الملاحظة «\(notes[index].title)».")
                return .success(["id": id, "title": notes[index].title], local: message)
            }
        case "delete_note":
            guard let id = Args.string(args, "id"), find(id) != nil else { return missing(language) }
            return mutate(language) { notes in
                let title = notes.first { $0.id.uuidString == id }?.title ?? ""
                notes.removeAll { $0.id.uuidString == id }
                let message = Copy.pick(language, en: "Deleted the note “\(title)”.", ar: "حُذفت الملاحظة «\(title)».")
                return .success(["id": id], local: message)
            }
        default:
            return .silent("unknown_tool", "Unknown notes tool.")
        }
    }

    private static func read(query: String?, language: AppLanguage) -> ToolOutcome {
        do {
            var notes = try NotesStore.shared.list().sorted { $0.updatedAt > $1.updatedAt }
            if let query = query {
                notes = notes.filter {
                    $0.title.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil
                        || $0.body.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil
                }
            }
            let truncated = notes.count > 15
            let shown = notes.prefix(15).map { note -> [String: Any] in
                let body = note.body.count > 1500 ? String(note.body.prefix(1500)) : note.body
                return [
                    "id": note.id.uuidString,
                    "title": note.title,
                    "body": body,
                    "updated": DateParsing.isoLocal(note.updatedAt),
                    "body_truncated": note.body.count > 1500
                ]
            }
            var fields: [String: Any] = ["notes": shown]
            if truncated { fields["truncated"] = true }
            return .success(fields)
        } catch {
            return .failure(
                "notes_unreadable",
                Copy.pick(language, en: "I couldn't read the notes saved in Rafiq.", ar: "تعذّر قراءة الملاحظات المحفوظة في رفيق.")
            )
        }
    }

    private static func mutate(_ language: AppLanguage, change: (inout [Note]) -> ToolOutcome) -> ToolOutcome {
        do {
            var notes = try NotesStore.shared.list()
            let outcome = change(&notes)
            guard outcome.result["ok"] as? Bool == true else { return outcome }
            try NotesStore.shared.replace(notes)
            return outcome
        } catch {
            return .failure(
                "notes_failed",
                Copy.pick(language, en: "I couldn't save notes on this iPhone.", ar: "تعذّر حفظ الملاحظات على هذا الآيفون.")
            )
        }
    }

    private static func find(_ id: String) -> Note? {
        (try? NotesStore.shared.list())?.first { $0.id.uuidString == id }
    }

    private static func missing(_ language: AppLanguage) -> ToolOutcome {
        .failure(
            "not_found",
            Copy.pick(language, en: "I couldn't find that note.", ar: "لم أجد تلك الملاحظة.")
        )
    }

    private static func preview(_ body: String) -> String {
        let flat = body.replacingOccurrences(of: "\n", with: " ")
        if flat.count <= 80 { return flat }
        return String(flat.prefix(80)) + "…"
    }
}
