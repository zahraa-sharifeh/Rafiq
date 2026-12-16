import SwiftUI

@main
struct RafiqApp: App {
    @StateObject private var settings: SettingsStore
    @StateObject private var chat: ChatModel

    init() {
        let settings = SettingsStore()
        _settings = StateObject(wrappedValue: settings)
        _chat = StateObject(wrappedValue: ChatModel(settings: settings))
    }

    var body: some Scene {
        WindowGroup {
            ChatScreen(chat: chat, listener: chat.listener)
                .environmentObject(settings)
                .environment(\.layoutDirection, settings.language.layoutDirection)
                .environment(\.locale, settings.language.locale)
        }
    }
}
