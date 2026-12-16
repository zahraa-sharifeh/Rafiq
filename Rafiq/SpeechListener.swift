import AVFoundation
import Foundation
import Speech

enum SpeechError: Error {
    case deniedSpeech
    case restrictedSpeech
    case deniedMic
    case unavailable
    case silent
    case failed(String)
}

@MainActor
final class SpeechListener: ObservableObject {
    @Published private(set) var transcript = ""
    @Published private(set) var isListening = false

    var onFailure: (@MainActor (SpeechError) -> Void)?

    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var session = 0
    private var tapInstalled = false

    func start(language: AppLanguage) async throws {
        if isListening { return }
        session += 1
        let current = session
        try await preparePermissions()
        guard session == current else { return }

        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: language.speechCode)), recognizer.isAvailable else {
            throw SpeechError.unavailable
        }

        let audio = AVAudioSession.sharedInstance()
        do {
            try audio.setCategory(.playAndRecord, mode: .default, options: [.duckOthers, .defaultToSpeaker])
            try audio.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            throw SpeechError.failed(error.localizedDescription)
        }

        let recognition = SFSpeechAudioBufferRecognitionRequest()
        recognition.shouldReportPartialResults = true
        recognition.taskHint = .dictation
        request = recognition

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            teardown(clearTranscript: true)
            throw SpeechError.failed("The microphone didn't start.")
        }
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            recognition.append(buffer)
        }
        tapInstalled = true

        engine.prepare()
        do {
            try engine.start()
        } catch {
            teardown(clearTranscript: true)
            throw SpeechError.failed(error.localizedDescription)
        }

        transcript = ""
        isListening = true
        AudioGate.isListening = true
        task = recognizer.recognitionTask(with: recognition) { [weak self] result, error in
            Task { @MainActor in
                self?.handle(result: result, error: error, session: current)
            }
        }
    }

    func stop() -> String {
        let spoken = transcript
        teardown(clearTranscript: true)
        return spoken
    }

    private func preparePermissions() async throws {
        let speech = await requestSpeechAuthorization()
        switch speech {
        case .authorized:
            break
        case .restricted:
            throw SpeechError.restrictedSpeech
        case .denied, .notDetermined:
            throw SpeechError.deniedSpeech
        @unknown default:
            throw SpeechError.deniedSpeech
        }
        let mic = await requestMicrophone()
        guard mic else { throw SpeechError.deniedMic }
    }

    private func requestSpeechAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }

    private func requestMicrophone() async -> Bool {
        let session = AVAudioSession.sharedInstance()
        if session.recordPermission == .granted { return true }
        if session.recordPermission == .denied { return false }
        return await withCheckedContinuation { continuation in
            session.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    private func handle(result: SFSpeechRecognitionResult?, error: Error?, session current: Int) {
        guard session == current else { return }
        if let result = result {
            transcript = result.bestTranscription.formattedString
        }
        guard let error = error as NSError? else { return }
        if isCancellation(error) { return }
        if transcript.isEmpty {
            let spokenError: SpeechError = isSilence(error) ? .silent : .failed(error.localizedDescription)
            teardown(clearTranscript: true)
            onFailure?(spokenError)
        }
    }

    private func isCancellation(_ error: NSError) -> Bool {
        let text = error.localizedDescription.lowercased()
        if text.contains("cancel") { return true }
        if error.domain == "kAFAssistantErrorDomain" && (error.code == 216 || error.code == 203 || error.code == 301) {
            return true
        }
        return false
    }

    private func isSilence(_ error: NSError) -> Bool {
        let text = error.localizedDescription.lowercased()
        return text.contains("no speech") || error.code == 1110 || error.code == 1101
    }

    private func teardown(clearTranscript: Bool) {
        session += 1
        if tapInstalled {
            engine.inputNode.removeTap(onBus: 0)
            tapInstalled = false
        }
        if engine.isRunning {
            engine.stop()
        }
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        isListening = false
        AudioGate.isListening = false
        if clearTranscript {
            transcript = ""
        }
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }
}
