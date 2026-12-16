import Foundation

enum Copy {
    enum Key {
        case appName
        case emptyTitle
        case emptyStepKey
        case emptyStepTalk
        case emptyStepTools
        case missingKeyBanner
        case missingKeyDetail
        case placeholder
        case send
        case microphone
        case listening
        case thinking
        case settings
        case done
        case language
        case languageHelp
        case speakReplies
        case speakHelp
        case noArabicVoice
        case geminiSection
        case modelName
        case modelHelp
        case freeLimitHelp
        case resetModel
        case badModelName
        case apiKey
        case apiKeyPlaceholder
        case apiKeySavedPlaceholder
        case saveKey
        case keySaved
        case keyKept
        case keyEmpty
        case keychainFailed
        case keyRemoved
        case openAIStudio
        case conversationSection
        case clearChat
        case clearTitle
        case clearMessage
        case clearAction
        case removeKey
        case removeTitle
        case removeMessage
        case removeAction
        case cancel
        case privacyTitle
        case privacyBody
        case aboutBody
        case confirmTitle
        case confirmHint
        case confirmAction
        case youCancelled
        case needDecision
        case openAppSettings
        case openPhoneSettings
        case freeLimit
        case freeLimitBilling
        case badKey
        case network
        case blocked
        case malformed
        case emptyReply
        case cutOff
        case thoughtSignature
        case genericError
        case googleSaid
        case speechDenied
        case speechRestricted
        case micDenied
        case speechUnavailable
        case speechSilent
        case speechFailed
        case roundLimit
        case toolCalendarRead
        case toolCalendarWrite
        case toolRemindersRead
        case toolRemindersWrite
        case toolContacts
        case toolLocation
        case toolNotesRead
        case toolNotesWrite
    }

    static func text(_ key: Key, _ language: AppLanguage) -> String {
        let pair = pair(key)
        return language == .arabic ? pair.ar : pair.en
    }

    static func pick(_ language: AppLanguage, en: String, ar: String) -> String {
        language == .arabic ? ar : en
    }

    static func withGoogle(_ friendly: String, google: String, language: AppLanguage) -> String {
        let cleaned = google.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return friendly }
        let clipped = cleaned.count > 400 ? String(cleaned.prefix(400)) + "…" : cleaned
        return friendly + "\n\n" + text(.googleSaid, language) + " " + clipped
    }

    static func modelMissing(_ model: String, _ language: AppLanguage) -> String {
        pick(
            language,
            en: "Google doesn't have a model named “\(model)”. In Settings, use gemini-3.8-flash, or copy a model name from Google AI Studio.",
            ar: "لا يوجد عند Google نموذج باسم «\(model)». من الإعدادات استخدم gemini-3.8-flash، أو انسخ اسماً من Google AI Studio."
        )
    }

    private static func pair(_ key: Key) -> (en: String, ar: String) {
        switch key {
        case .appName:
            return ("Rafiq", "رفيق")
        case .emptyTitle:
            return ("Rafiq is ready when you are.", "رفيق جاهز عندما تكون أنت جاهزاً.")
        case .emptyStepKey:
            return ("1. Open Settings and paste a free Gemini key.", "١. افتح الإعدادات والصق مفتاح Gemini المجاني.")
        case .emptyStepTalk:
            return ("2. Type a message, or tap the microphone, speak, and tap it again.", "٢. اكتب رسالة، أو اضغط الميكروفون وتكلم ثم اضغطه مرة أخرى.")
        case .emptyStepTools:
            return ("3. Then try a note, your calendar, a reminder, a contact, or where you are.", "٣. بعدها جرّب ملاحظة، أو التقويم، أو تذكيراً، أو جهة اتصال، أو مكانك.")
        case .missingKeyBanner:
            return ("Add your free Gemini key in Settings.", "أضف مفتاح Gemini المجاني من الإعدادات.")
        case .missingKeyDetail:
            return ("Add a free Gemini API key in Settings before I can answer. Get it from Google AI Studio. It stays on this iPhone.", "أضف مفتاح Gemini المجاني من الإعدادات قبل أن أستطيع الإجابة. تحصل عليه من Google AI Studio. يبقى على هذا الآيفون.")
        case .placeholder:
            return ("Message", "رسالة")
        case .send:
            return ("Send", "إرسال")
        case .microphone:
            return ("Microphone", "الميكروفون")
        case .listening:
            return ("Listening… tap the microphone again to send.", "أستمع… اضغط الميكروفون مرة أخرى للإرسال.")
        case .thinking:
            return ("Thinking…", "أفكر…")
        case .settings:
            return ("Settings", "الإعدادات")
        case .done:
            return ("Done", "تم")
        case .language:
            return ("Language", "اللغة")
        case .languageHelp:
            return ("This changes the app and the voice right away. Apple's permission popups follow the iPhone's language.", "هذا يغيّر التطبيق والصوت فوراً. نوافذ إذن Apple تتبع لغة الآيفون.")
        case .speakReplies:
            return ("Speak replies", "اقرأ الردود بصوت")
        case .speakHelp:
            return ("Rafiq reads answers aloud. This changes right away.", "يقرأ رفيق الإجابات بصوت. يتغيّر هذا فوراً.")
        case .noArabicVoice:
            return ("This iPhone has no Arabic voice yet. On the iPhone open Settings, tap Accessibility, tap Spoken Content, tap Voices, tap Arabic, and download one.", "لا يوجد صوت عربي على هذا الآيفون بعد. افتح إعدادات الآيفون، ثم تسهيلات الاستخدام، ثم المحتوى المنطوق، ثم الأصوات، ثم العربية، ونزّل صوتاً.")
        case .geminiSection:
            return ("Gemini", "Gemini")
        case .modelName:
            return ("Model name", "اسم النموذج")
        case .modelHelp:
            return ("Saved as you type.", "يُحفظ بينما تكتب.")
        case .freeLimitHelp:
            return ("The default is gemini-3.8-flash. If you reach Google's free limit, wait, or paste another model name from Google AI Studio.", "الاسم الافتراضي gemini-3.8-flash. إذا وصلت إلى الحد المجاني من Google، انتظر، أو الصق اسم نموذج آخر من Google AI Studio.")
        case .resetModel:
            return ("Reset model name", "إعادة اسم النموذج")
        case .badModelName:
            return ("Use only letters, numbers, dots, dashes, and underscores.", "استخدم حروفاً وأرقاماً ونقاطاً وشرطات فقط.")
        case .apiKey:
            return ("API key", "مفتاح API")
        case .apiKeyPlaceholder:
            return ("Paste your Gemini API key", "الصق مفتاح Gemini")
        case .apiKeySavedPlaceholder:
            return ("A key is already saved", "يوجد مفتاح محفوظ")
        case .saveKey:
            return ("Save API key", "حفظ المفتاح")
        case .keySaved:
            return ("The key is saved on this iPhone.", "تم حفظ المفتاح على هذا الآيفون.")
        case .keyKept:
            return ("The saved key was kept.", "بقيت النسخة المحفوظة من المفتاح.")
        case .keyEmpty:
            return ("Paste a key first.", "الصق المفتاح أولاً.")
        case .keychainFailed:
            return ("This iPhone couldn't save the key in the Keychain. Try again.", "تعذّر حفظ المفتاح في سلسلة المفاتيح. حاول مرة أخرى.")
        case .keyRemoved:
            return ("The key was removed from this iPhone.", "حُذف المفتاح من هذا الآيفون.")
        case .openAIStudio:
            return ("Open Google AI Studio", "فتح Google AI Studio")
        case .conversationSection:
            return ("This iPhone", "هذا الآيفون")
        case .clearChat:
            return ("Clear chat", "مسح المحادثة")
        case .clearTitle:
            return ("Clear this chat?", "مسح هذه المحادثة؟")
        case .clearMessage:
            return ("Messages on this iPhone are deleted. Your notes and your API key stay.", "تُحذف الرسائل من هذا الآيفون. ملاحظاتك ومفتاحك يبقيان.")
        case .clearAction:
            return ("Clear", "مسح")
        case .removeKey:
            return ("Remove API key", "حذف المفتاح")
        case .removeTitle:
            return ("Remove the API key?", "حذف مفتاح API؟")
        case .removeMessage:
            return ("Rafiq will not be able to answer until you paste a key again.", "لن يستطيع رفيق الإجابة حتى تلصق مفتاحاً من جديد.")
        case .removeAction:
            return ("Remove", "حذف")
        case .cancel:
            return ("Cancel", "إلغاء")
        case .privacyTitle:
            return ("Privacy", "الخصوصية")
        case .privacyBody:
            return ("Your Gemini key stays in this iPhone's Keychain. Chats and notes stay on this iPhone. A message you send, and the tool result needed to answer it, goes to Google. Contact matches and your location are sent only when you ask about them. Speech recognition uses the microphone, and Apple may process the audio. Rafiq asks before it creates, changes, or deletes anything.", "يبقى مفتاح Gemini في سلسلة مفاتيح هذا الآيفون. تبقى المحادثة والملاحظات على الآيفون. الرسالة التي ترسلها، ونتيجة الأداة اللازمة للإجابة، تذهبان إلى Google. تُرسل جهات الاتصال المطابقة وموقعك فقط عندما تسأل عنهما. التعرّف على الكلام يستخدم الميكروفون، وقد تعالج Apple الصوت. يسأل رفيق قبل أن ينشئ أو يغيّر أو يحذف أي شيء.")
        case .aboutBody:
            return ("Rafiq listens when you tap the microphone in this app. It does not use Siri, push notifications, or iCloud. A free Apple ID is enough.", "يستمع رفيق عندما تضغط الميكروفون داخل التطبيق. لا يستخدم Siri ولا الإشعارات ولا iCloud. حساب Apple المجاني يكفي.")
        case .confirmTitle:
            return ("Please confirm", "يحتاج هذا إلى موافقتك")
        case .confirmHint:
            return ("Tap Confirm or Cancel. You can also say yes or no.", "اضغط تأكيد أو إلغاء. يمكنك أيضاً أن تقول نعم أو لا.")
        case .confirmAction:
            return ("Confirm", "تأكيد")
        case .youCancelled:
            return ("Cancelled. I didn't change anything.", "تم الإلغاء. لم أغيّر شيئاً.")
        case .needDecision:
            return ("Tap Confirm or Cancel first. You can also reply yes or no.", "اضغط تأكيد أو إلغاء أولاً. يمكنك أيضاً أن تجيب بنعم أو لا.")
        case .openAppSettings:
            return ("Open Rafiq Settings", "فتح إعدادات رفيق")
        case .openPhoneSettings:
            return ("Open iPhone Settings", "فتح إعدادات الآيفون")
        case .freeLimit:
            return ("Google's free limit for this model has been reached. Wait a little, then try again. Daily limits reset at midnight Pacific time. You can also change the model name in Settings.", "وصلنا إلى الحد المجاني من Google لهذا النموذج. انتظر قليلاً ثم حاول مرة أخرى. يتجدد الحد اليومي عند منتصف الليل بتوقيت المحيط الهادئ. يمكنك أيضاً تغيير اسم النموذج من الإعدادات.")
        case .freeLimitBilling:
            return ("Google is asking this key to use a paid plan. Rafiq does not charge you. Create a new API key in Google AI Studio with a free project, and paste it in Settings. Do not add a credit card unless you decide to.", "يطلب Google أن يستخدم هذا المفتاح خطة مدفوعة. رفيق لا يأخذ منك مالاً. أنشئ مفتاحاً جديداً في Google AI Studio بمشروع مجاني، والصقه في الإعدادات. لا تضف بطاقة دفع إلا إذا قررت ذلك بنفسك.")
        case .badKey:
            return ("Google rejected that API key. In Settings, paste a key from Google AI Studio.", "رفض Google مفتاح API هذا. من الإعدادات الصق مفتاحاً من Google AI Studio.")
        case .network:
            return ("The iPhone couldn't reach Google. Check Wi-Fi or cellular data, then try again.", "تعذّر على الآيفون الوصول إلى Google. تحقق من Wi-Fi أو البيانات الخلوية، ثم حاول مرة أخرى.")
        case .blocked:
            return ("Google's safety filters blocked that. Try saying it a different way.", "حظرته فلاتر الأمان في Google. جرّب أن تقوله بطريقة أخرى.")
        case .malformed:
            return ("Gemini tried to use a tool but the request was garbled. Please say that again.", "حاول Gemini استخدام أداة لكن الطلب كان ناقصاً. قل ذلك مرة أخرى.")
        case .emptyReply:
            return ("Gemini returned an empty reply. Try again.", "أعاد Gemini رداً فارغاً. حاول مرة أخرى.")
        case .cutOff:
            return ("The reply was cut off.", "انقطع الرد.")
        case .thoughtSignature:
            return ("Rafiq lost part of the conversation, so Google rejected it. Open Settings and clear the chat, then try again.", "فقد رفيق جزءاً من المحادثة، فرفضها Google. افتح الإعدادات وامسح المحادثة، ثم حاول مرة أخرى.")
        case .genericError:
            return ("Gemini couldn't answer.", "تعذّر على Gemini الإجابة.")
        case .googleSaid:
            return ("Google said:", "قال Google:")
        case .speechDenied:
            return ("Speech recognition is off. Open iPhone Settings, tap Privacy & Security, tap Speech Recognition, and turn on Rafiq.", "التعرّف على الكلام مغلق. افتح إعدادات الآيفون، ثم الخصوصية والأمان، ثم التعرّف على الكلام، وفعّل رفيق.")
        case .speechRestricted:
            return ("Speech recognition is restricted on this iPhone, so Rafiq can't use the microphone.", "التعرّف على الكلام مقيّد على هذا الآيفون، لذلك لا يستطيع رفيق استخدام الميكروفون.")
        case .micDenied:
            return ("The microphone is off. Open iPhone Settings, tap Privacy & Security, tap Microphone, and turn on Rafiq.", "الميكروفون مغلق. افتح إعدادات الآيفون، ثم الخصوصية والأمان، ثم الميكروفون، وفعّل رفيق.")
        case .speechUnavailable:
            return ("Speech recognition isn't available for this language right now. You can still type.", "التعرّف على الكلام غير متاح لهذه اللغة الآن. يمكنك الكتابة.")
        case .speechSilent:
            return ("I didn't hear anything. Move a little closer and try again.", "لم أسمع شيئاً. اقترب قليلاً وحاول مرة أخرى.")
        case .speechFailed:
            return ("Speech recognition stopped.", "توقف التعرّف على الكلام.")
        case .roundLimit:
            return ("I stopped so we don't use up the free Google limit. Ask again if you still need this.", "توقفت حتى لا نستهلك الحد المجاني من Google. اسأل مرة أخرى إذا كنت ما زلت تحتاج هذا.")
        case .toolCalendarRead:
            return ("Checking your calendar…", "أراجع تقويمك…")
        case .toolCalendarWrite:
            return ("Updating your calendar…", "أعدّل تقويمك…")
        case .toolRemindersRead:
            return ("Checking your reminders…", "أراجع تذكيراتك…")
        case .toolRemindersWrite:
            return ("Updating your reminders…", "أعدّل تذكيراتك…")
        case .toolContacts:
            return ("Searching your contacts. Matches are sent to Google.", "أبحث في جهات الاتصال. تُرسل النتائج المطابقة إلى Google.")
        case .toolLocation:
            return ("Getting your location for this answer.", "أحدد موقعك لهذه الإجابة.")
        case .toolNotesRead:
            return ("Checking your notes…", "أراجع ملاحظاتك…")
        case .toolNotesWrite:
            return ("Updating your notes…", "أعدّل ملاحظاتك…")
        }
    }
}
