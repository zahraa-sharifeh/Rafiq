import SwiftUI

struct SettingsScreen: View {
    @EnvironmentObject private var settings: SettingsStore
    @ObservedObject var chat: ChatModel
    @Environment(\.dismiss) private var dismiss

    @State private var keyDraft = ""
    @State private var keyNotice: KeyNotice?
    @State private var confirmClear = false
    @State private var confirmRemove = false

    private var language: AppLanguage { settings.language }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker(Copy.text(.language, language), selection: $settings.language) {
                        ForEach(AppLanguage.allCases) { item in
                            Text(item.title).tag(item)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    Text(Copy.text(.languageHelp, language))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    if settings.language == .arabic && !SpeechSpeaker.hasVoice(for: .arabic) {
                        Text(Copy.text(.noArabicVoice, language))
                            .font(.footnote)
                            .foregroundStyle(Color.rafiqDanger)
                    }
                } header: {
                    Text(Copy.text(.language, language))
                }

                Section {
                    Toggle(Copy.text(.speakReplies, language), isOn: $settings.speakReplies)
                    Text(Copy.text(.speakHelp, language))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section {
                    LabeledContent(Copy.text(.modelName, language)) {
                        TextField(GeminiConfig.defaultModel, text: $settings.modelName)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                            .keyboardType(.asciiCapable)
                    }
                    Text(Copy.text(.modelHelp, language))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text(Copy.text(.freeLimitHelp, language))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    if !settings.modelName.isEmpty && !GeminiConfig.isValidModel(settings.resolvedModel) {
                        Text(Copy.text(.badModelName, language))
                            .font(.footnote)
                            .foregroundStyle(Color.rafiqDanger)
                    }
                    Button(Copy.text(.resetModel, language)) {
                        settings.modelName = GeminiConfig.defaultModel
                    }
                    LabeledContent(Copy.text(.apiKey, language)) {
                        SecureField(keyPlaceholder, text: $keyDraft)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled(true)
                            .keyboardType(.asciiCapable)
                    }
                    Button(Copy.text(.saveKey, language)) {
                        saveDraft()
                    }
                    .disabled(keyDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    if let keyNotice = keyNotice {
                        Text(noticeText(keyNotice))
                            .font(.footnote)
                            .foregroundStyle(keyNotice == .failed || keyNotice == .empty ? Color.rafiqDanger : Color.primary)
                    }
                    if let url = URL(string: "https://aistudio.google.com/apikey") {
                        Link(Copy.text(.openAIStudio, language), destination: url)
                    }
                    if settings.hasAPIKey {
                        Button(Copy.text(.removeKey, language), role: .destructive) {
                            confirmRemove = true
                        }
                    }
                } header: {
                    Text(Copy.text(.geminiSection, language))
                }

                Section {
                    Button(Copy.text(.clearChat, language), role: .destructive) {
                        confirmClear = true
                    }
                } header: {
                    Text(Copy.text(.conversationSection, language))
                }

                Section {
                    Text(Copy.text(.privacyBody, language))
                        .font(.footnote)
                    Text(Copy.text(.aboutBody, language))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } header: {
                    Text(Copy.text(.privacyTitle, language))
                }
            }
            .navigationTitle(Copy.text(.settings, language))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(Copy.text(.done, language)) {
                        saveDraft()
                        dismiss()
                    }
                }
            }
            .alert(Copy.text(.clearTitle, language), isPresented: $confirmClear) {
                Button(Copy.text(.clearAction, language), role: .destructive) {
                    chat.clear()
                }
                Button(Copy.text(.cancel, language), role: .cancel) {}
            } message: {
                Text(Copy.text(.clearMessage, language))
            }
            .onDisappear {
                saveDraft()
            }
            .alert(Copy.text(.removeTitle, language), isPresented: $confirmRemove) {
                Button(Copy.text(.removeAction, language), role: .destructive) {
                    settings.removeKey()
                    keyDraft = ""
                    keyNotice = .removed
                }
                Button(Copy.text(.cancel, language), role: .cancel) {}
            } message: {
                Text(Copy.text(.removeMessage, language))
            }
        }
    }

    private var keyPlaceholder: String {
        if settings.hasAPIKey {
            return Copy.text(.apiKeySavedPlaceholder, language)
        }
        return Copy.text(.apiKeyPlaceholder, language)
    }

    private func saveDraft() {
        let trimmed = keyDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        keyNotice = settings.saveKey(keyDraft)
        if keyNotice == .saved {
            keyDraft = ""
        }
    }

    private func noticeText(_ notice: KeyNotice) -> String {
        switch notice {
        case .saved:
            return Copy.text(.keySaved, language)
        case .kept:
            return Copy.text(.keyKept, language)
        case .empty:
            return Copy.text(.keyEmpty, language)
        case .failed:
            return Copy.text(.keychainFailed, language)
        case .removed:
            return Copy.text(.keyRemoved, language)
        }
    }
}
