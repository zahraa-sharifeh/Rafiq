import SwiftUI
import UIKit

struct ChatScreen: View {
    @ObservedObject var chat: ChatModel
    @ObservedObject var listener: SpeechListener
    @EnvironmentObject private var settings: SettingsStore
    @FocusState private var fieldFocused: Bool
    @State private var showSettings = false

    private var language: AppLanguage { settings.language }

    var body: some View {
        NavigationStack {
            ZStack {
                Color.rafiqBackground.ignoresSafeArea()
                VStack(spacing: 0) {
                    if !settings.hasAPIKey {
                        Button {
                            showSettings = true
                        } label: {
                            Text(Copy.text(.missingKeyBanner, language))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color.rafiqMicIcon)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                                .background(Color.rafiqMic)
                        }
                        .accessibilityHint(Copy.text(.openAppSettings, language))
                    }
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(alignment: .leading, spacing: 12) {
                                if chat.messages.isEmpty {
                                    emptyState
                                }
                                ForEach(chat.messages) { message in
                                    MessageRow(message: message, language: language) {
                                        showSettings = true
                                    }
                                }
                                Color.clear.frame(height: 1).id("bottom")
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                        }
                        .scrollDismissesKeyboard(.interactively)
                        .onChange(of: chat.messages.count) { _ in
                            scroll(proxy)
                        }
                        .onAppear { scroll(proxy) }
                    }
                    composer
                }
            }
            .navigationTitle(Copy.text(.appName, language))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel(Copy.text(.settings, language))
                }
            }
        }
        .tint(Color.rafiqMic)
        .sheet(isPresented: $showSettings) {
            SettingsScreen(chat: chat)
                .environmentObject(settings)
                .environment(\.layoutDirection, language.layoutDirection)
                .environment(\.locale, language.locale)
        }
    }

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(Copy.text(.emptyTitle, language))
                .font(.title3.weight(.semibold))
            if !settings.hasAPIKey {
                Text(Copy.text(.emptyStepKey, language))
            }
            Text(Copy.text(.emptyStepTalk, language))
            Text(Copy.text(.emptyStepTools, language))
        }
        .foregroundStyle(Color.primary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.rafiqSurface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var composer: some View {
        VStack(spacing: 12) {
            if let pending = chat.pending {
                VStack(alignment: .leading, spacing: 10) {
                    Text(Copy.text(.confirmTitle, language))
                        .font(.headline)
                    Text(pending.summary)
                        .font(.body)
                    Text(Copy.text(.confirmHint, language))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    HStack(spacing: 10) {
                        Button(Copy.text(.cancel, language)) {
                            Task { await chat.cancelPending() }
                        }
                        .buttonStyle(.bordered)
                        Button(Copy.text(.confirmAction, language)) {
                            Task { await chat.confirmPending() }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .disabled(chat.isBusy)
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.rafiqSurface)
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }

            if chat.isBusy {
                HStack(spacing: 8) {
                    ProgressView()
                    Text(chat.statusLine ?? Copy.text(.thinking, language))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 0)
                }
            } else if listener.isListening {
                Text(listener.transcript.isEmpty ? Copy.text(.listening, language) : listener.transcript)
                    .font(.body)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Button {
                Task { await chat.micTapped() }
            } label: {
                Image(systemName: listener.isListening ? "stop.fill" : "mic.fill")
                    .font(.system(size: fieldFocused ? 22 : 30, weight: .semibold))
                    .foregroundStyle(Color.rafiqMicIcon)
                    .frame(width: fieldFocused ? 64 : 88, height: fieldFocused ? 64 : 88)
                    .background(Color.rafiqMic)
                    .clipShape(Circle())
                    .overlay(
                        Circle()
                            .stroke(Color.rafiqMic, lineWidth: listener.isListening ? 4 : 0)
                            .padding(-6)
                    )
            }
            .disabled(micDisabled)
            .accessibilityLabel(listener.isListening ? Copy.text(.listening, language) : Copy.text(.microphone, language))

            HStack(alignment: .bottom, spacing: 8) {
                TextField(Copy.text(.placeholder, language), text: $chat.draft, axis: .vertical)
                    .lineLimit(1...4)
                    .focused($fieldFocused)
                    .disabled(listener.isListening)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Color.rafiqSurface)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                Button(Copy.text(.send, language)) {
                    fieldFocused = false
                    Task { await chat.sendDraft() }
                }
                .buttonStyle(.borderedProminent)
                .disabled(sendDisabled)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 10)
        .background(Color.rafiqBackground)
    }

    private var micDisabled: Bool {
        if listener.isListening { return false }
        return chat.isBusy || chat.isRequestingMic
    }

    private var sendDisabled: Bool {
        chat.isBusy || listener.isListening || chat.draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private func scroll(_ proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.2)) {
            proxy.scrollTo("bottom", anchor: .bottom)
        }
    }
}

private struct MessageRow: View {
    let message: ChatMessage
    let language: AppLanguage
    let openAppSettings: () -> Void

    var body: some View {
        HStack {
            if message.role == .user { Spacer(minLength: 36) }
            VStack(alignment: .leading, spacing: 8) {
                Text(message.text)
                    .font(.body)
                    .foregroundStyle(textColor)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if message.settingsLink == .app {
                    Button(Copy.text(.openAppSettings, language), action: openAppSettings)
                        .font(.subheadline.weight(.semibold))
                }
                if message.settingsLink == .system {
                    Button(Copy.text(.openPhoneSettings, language)) {
                        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                        UIApplication.shared.open(url)
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(background)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .frame(maxWidth: 280, alignment: message.role == .user ? .trailing : .leading)
            if message.role != .user { Spacer(minLength: 36) }
        }
    }

    private var background: Color {
        switch message.role {
        case .user:
            return .rafiqUserBubble
        case .assistant:
            return .rafiqAssistantBubble
        case .error:
            return .rafiqDangerSurface
        }
    }

    private var textColor: Color {
        switch message.role {
        case .user:
            return .rafiqOnUser
        case .error:
            return .rafiqDanger
        case .assistant:
            return .primary
        }
    }
}
