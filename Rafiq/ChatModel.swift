import Foundation

@MainActor
final class ChatModel: ObservableObject {
    @Published private(set) var messages: [ChatMessage] = []
    @Published var draft = ""
    @Published private(set) var isBusy = false
    @Published private(set) var isRequestingMic = false
    @Published private(set) var statusLine: String?
    @Published private(set) var pending: PendingPrompt?

    let listener = SpeechListener()
    let settings: SettingsStore
    private let speaker = SpeechSpeaker()
    private var contents: [[String: Any]] = []
    private var batch: [PendingCall] = []
    private var turn = 0
    private var rounds = 0
    private var speechFallback = ""

    init(settings: SettingsStore) {
        self.settings = settings
        listener.onFailure = { [weak self] error in
            self?.showSpeech(error)
        }
        load()
    }

    func micTapped() async {
        if listener.isListening {
            let text = listener.stop().trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty else {
                show(Copy.text(.speechSilent, settings.language), role: .error, link: .none, speak: false)
                return
            }
            if pending != nil {
                await decide(text)
                return
            }
            guard !isBusy else { return }
            await send(text)
            return
        }
        guard !isBusy, !isRequestingMic else { return }
        speaker.stop()
        isRequestingMic = true
        do {
            try await listener.start(language: settings.language)
        } catch let error as SpeechError {
            showSpeech(error)
        } catch {
            show(Copy.text(.speechFailed, settings.language), role: .error, link: .none, speak: true)
        }
        isRequestingMic = false
    }

    func sendDraft() async {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        if pending != nil {
            draft = ""
            await decide(text)
            return
        }
        guard !isBusy else { return }
        draft = ""
        await send(text)
    }

    func confirmPending() async {
        guard let prompt = pending, !isBusy else { return }
        speaker.stop()
        isBusy = true
        let myTurn = turn
        let call = batch[prompt.index]
        statusLine = ToolCatalog.status(for: call.name, writing: true, language: settings.language)
        let outcome = await ToolCatalog.perform(call.name, call.args, settings.language)
        guard myTurn == turn else { return }
        store(outcome, at: prompt.index)
        pending = nil
        await fillBatch(myTurn)
    }

    func cancelPending() async {
        guard let prompt = pending, !isBusy else { return }
        speaker.stop()
        let myTurn = turn
        let message = Copy.text(.youCancelled, settings.language)
        batch[prompt.index].result = [
            "ok": false,
            "error_code": "cancelled",
            "message": "The user said no. Nothing was changed."
        ]
        batch[prompt.index].localMessage = message
        show(message, role: .assistant, link: .none, speak: false)
        pending = nil
        await fillBatch(myTurn)
    }

    func clear() {
        turn += 1
        speaker.stop()
        if listener.isListening {
            _ = listener.stop()
        }
        messages = []
        contents = []
        batch = []
        pending = nil
        isBusy = false
        statusLine = nil
        speechFallback = ""
        rounds = 0
        save()
    }

    private func decide(_ text: String) async {
        guard let consent = Consent.interpret(text) else {
            show(Copy.text(.needDecision, settings.language), role: .error, link: .none, speak: false)
            return
        }
        if consent {
            await confirmPending()
        } else {
            await cancelPending()
        }
    }

    private func send(_ text: String) async {
        guard !isBusy, pending == nil else { return }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        speaker.stop()
        if listener.isListening {
            _ = listener.stop()
        }
        isBusy = true
        turn += 1
        let myTurn = turn
        rounds = 0
        speechFallback = ""
        messages.append(ChatMessage(role: .user, text: trimmed))
        contents.append(["role": "user", "parts": [["text": trimmed]]])
        save()
        await continueWithModel(myTurn)
    }

    private func continueWithModel(_ myTurn: Int) async {
        guard myTurn == turn else { return }
        guard GeminiConfig.isValidModel(settings.resolvedModel) else {
            show(Copy.text(.badModelName, settings.language), role: .error, link: .app, speak: true)
            isBusy = false
            statusLine = nil
            return
        }
        guard let apiKey = settings.apiKey() else {
            show(Copy.text(.missingKeyDetail, settings.language), role: .error, link: .app, speak: true)
            isBusy = false
            statusLine = nil
            save()
            return
        }
        rounds += 1
        if rounds > 4 {
            show(Copy.text(.roundLimit, settings.language), role: .error, link: .none, speak: true)
            isBusy = false
            statusLine = nil
            save()
            return
        }
        trimHistory()
        isBusy = true
        statusLine = Copy.text(.thinking, settings.language)
        do {
            let reply = try await GeminiClient.generate(
                contents: contents,
                system: systemText(),
                model: settings.resolvedModel,
                apiKey: apiKey,
                language: settings.language
            )
            guard myTurn == turn else { return }
            contents.append(["role": "model", "parts": reply.parts])
            if reply.calls.isEmpty {
                var text = reply.text
                if reply.finishReason == "MAX_TOKENS" && !text.isEmpty {
                    text += "\n" + Copy.text(.cutOff, settings.language)
                }
                if text.isEmpty {
                    text = reply.finishReason == "MALFORMED_FUNCTION_CALL"
                        ? Copy.text(.malformed, settings.language)
                        : Copy.text(.emptyReply, settings.language)
                    show(text, role: .error, link: .none, speak: true)
                } else {
                    show(text, role: .assistant, link: .none, speak: true)
                }
                speechFallback = ""
                isBusy = false
                statusLine = nil
                save()
                return
            }
            if !reply.text.isEmpty {
                show(reply.text, role: .assistant, link: .none, speak: false)
            }
            batch = reply.calls.map {
                PendingCall(name: $0.name, args: $0.args, id: $0.id, result: nil, localMessage: nil, settingsLink: .none)
            }
            await fillBatch(myTurn)
        } catch let failure as GeminiFailure {
            guard myTurn == turn else { return }
            let link: SettingsLink = failure.opensAppSettings ? .app : .none
            show(failure.text, role: .error, link: link, speak: true)
            isBusy = false
            statusLine = nil
            save()
        } catch {
            guard myTurn == turn else { return }
            show(Copy.text(.genericError, settings.language), role: .error, link: .none, speak: true)
            isBusy = false
            statusLine = nil
            save()
        }
    }

    private func fillBatch(_ myTurn: Int) async {
        guard myTurn == turn else { return }
        for index in batch.indices where batch[index].result == nil {
            let call = batch[index]
            if ToolCatalog.isMutation(call.name),
               let summary = ToolCatalog.summary(call.name, call.args, settings.language) {
                pending = PendingPrompt(index: index, summary: summary)
                isBusy = false
                statusLine = nil
                if settings.speakReplies {
                    speaker.speak(summary, language: settings.language)
                }
                save()
                return
            }
            statusLine = ToolCatalog.status(for: call.name, writing: ToolCatalog.isMutation(call.name), language: settings.language)
            let outcome = await ToolCatalog.perform(call.name, call.args, settings.language)
            guard myTurn == turn else { return }
            store(outcome, at: index)
        }
        await finishBatch(myTurn)
    }

    private func finishBatch(_ myTurn: Int) async {
        guard myTurn == turn else { return }
        pending = nil
        let parts: [[String: Any]] = batch.map { call in
            var response: [String: Any] = [
                "name": call.name,
                "response": call.result ?? ["ok": false, "error_code": "missing", "message": "The tool did not run."]
            ]
            if let id = call.id, !id.isEmpty {
                response["id"] = id
            }
            return ["functionResponse": response]
        }
        contents.append(["role": "user", "parts": parts])
        let locals = batch.compactMap { $0.localMessage }.filter { !$0.isEmpty }
        speechFallback = locals.joined(separator: " ")
        let successfulRead = batch.contains { call in
            (call.result?["ok"] as? Bool == true) && !ToolCatalog.isMutation(call.name)
        }
        let silentProblem = batch.contains { call in
            call.localMessage == nil && (call.result?["ok"] as? Bool != true)
        }
        save()
        if successfulRead || silentProblem {
            await continueWithModel(myTurn)
        } else {
            if settings.speakReplies && !speechFallback.isEmpty {
                speaker.speak(speechFallback, language: settings.language)
            }
            speechFallback = ""
            isBusy = false
            statusLine = nil
        }
    }

    private func store(_ outcome: ToolOutcome, at index: Int) {
        batch[index].result = outcome.result
        batch[index].localMessage = outcome.localMessage
        batch[index].settingsLink = outcome.settingsLink
        guard let local = outcome.localMessage else { return }
        let ok = outcome.result["ok"] as? Bool == true
        show(local, role: ok ? .assistant : .error, link: outcome.settingsLink, speak: false)
    }

    private func show(_ text: String, role: ChatMessage.Role, link: SettingsLink, speak: Bool) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        messages.append(ChatMessage(role: role, text: trimmed, settingsLink: link))
        if speak && settings.speakReplies {
            let spoken = speechFallback.isEmpty ? trimmed : speechFallback + " " + trimmed
            speaker.speak(spoken, language: settings.language)
            speechFallback = ""
        }
    }

    private func showSpeech(_ error: SpeechError) {
        let language = settings.language
        switch error {
        case .deniedSpeech:
            show(Copy.text(.speechDenied, language), role: .error, link: .system, speak: true)
        case .restrictedSpeech:
            show(Copy.text(.speechRestricted, language), role: .error, link: .none, speak: true)
        case .deniedMic:
            show(Copy.text(.micDenied, language), role: .error, link: .system, speak: true)
        case .unavailable:
            show(Copy.text(.speechUnavailable, language), role: .error, link: .none, speak: true)
        case .silent:
            show(Copy.text(.speechSilent, language), role: .error, link: .none, speak: false)
        case .failed(let detail):
            let base = Copy.text(.speechFailed, language)
            let text = detail.isEmpty ? base : base + "\n" + detail
            show(text, role: .error, link: .none, speak: true)
        }
    }

    private func systemText() -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "EEEE, yyyy-MM-dd HH:mm"
        let now = formatter.string(from: Date())
        let languageName = settings.language == .arabic ? "Arabic" : "English"
        return """
        You are Rafiq, a voice assistant on the user's iPhone.
        Now: \(now). Time zone: \(TimeZone.current.identifier).
        Reply in \(languageName), in short sentences that sound natural spoken aloud.
        Use tools for the calendar, reminders, contacts, current location, and notes stored in Rafiq.
        To create, change, or delete anything, call the tool. The phone asks the user to confirm before it runs. Do not say it is done until a tool result says it succeeded.
        If a tool result says the user cancelled, or a permission is off, say that plainly in one sentence. Do not retry unless they ask.
        Do not invent events, contacts, places, or notes.
        Dates you send to tools must be local time in the form yyyy-MM-dd'T'HH:mm:ss with no time zone suffix.
        Keep replies under 40 words unless the user asks for a list.
        """
    }

    private func trimHistory() {
        while contents.count > 20 {
            contents.removeFirst()
        }
        while let first = contents.first, isFunctionResponse(first) {
            contents.removeFirst()
        }
    }

    private func isFunctionResponse(_ content: [String: Any]) -> Bool {
        guard let parts = content["parts"] as? [[String: Any]] else { return false }
        return parts.contains { $0["functionResponse"] != nil }
    }

    private func isUnansweredCall(_ content: [String: Any]) -> Bool {
        guard (content["role"] as? String) == "model",
              let parts = content["parts"] as? [[String: Any]] else { return false }
        return parts.contains { $0["functionCall"] != nil }
    }

    private func load() {
        guard let url = AppFiles.file("rafiq-history.json"),
              let data = try? Data(contentsOf: url),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              (root["version"] as? Int) == 1,
              let messagesJSON = root["messages"],
              let storedContents = root["contents"] as? [[String: Any]],
              JSONSerialization.isValidJSONObject(messagesJSON),
              let messagesData = try? JSONSerialization.data(withJSONObject: messagesJSON),
              let decoded = try? JSONDecoder().decode([ChatMessage].self, from: messagesData) else { return }
        messages = decoded
        contents = storedContents
        if let last = contents.last, isUnansweredCall(last) {
            contents.removeLast()
        }
    }

    private func save() {
        guard let url = AppFiles.file("rafiq-history.json") else { return }
        do {
            let messagesData = try JSONEncoder().encode(messages)
            let messagesJSON = try JSONSerialization.jsonObject(with: messagesData)
            let root: [String: Any] = ["version": 1, "messages": messagesJSON, "contents": contents]
            guard JSONSerialization.isValidJSONObject(root) else { return }
            let data = try JSONSerialization.data(withJSONObject: root, options: [.prettyPrinted])
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        } catch {
            return
        }
    }
}
