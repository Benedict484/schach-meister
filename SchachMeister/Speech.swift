import Combine
import Foundation
import AVFoundation

/// Vorlesen mit der echten iOS-Stimme (kein eSpeak).
/// Es wird eine männliche deutsche Stimme bevorzugt, z. B. „Markus“.
final class SpeechManager: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    @Published var currentText: String = "Willkommen bei Schach-Meister. Wähle unten aus, was du machen möchtest."
    @Published var isSpeaking = false
    @Published var selectedVoiceID: String {
        didSet { UserDefaults.standard.set(selectedVoiceID, forKey: "voiceID") }
    }
    @Published var rate: Double {
        didSet { UserDefaults.standard.set(rate, forKey: "speechRate") }
    }
    @Published var autoSpeak: Bool {
        didSet { UserDefaults.standard.set(autoSpeak, forKey: "autoSpeak") }
    }

    private let synthesizer = AVSpeechSynthesizer()

    override init() {
        let defaults = UserDefaults.standard
        self.selectedVoiceID = defaults.string(forKey: "voiceID") ?? ""
        let savedRate = defaults.double(forKey: "speechRate")
        self.rate = savedRate == 0 ? 0.48 : savedRate
        self.autoSpeak = defaults.object(forKey: "autoSpeak") as? Bool ?? true
        super.init()
        synthesizer.delegate = self
        if selectedVoiceID.isEmpty {
            selectedVoiceID = SpeechManager.preferredMaleGermanVoice()?.identifier ?? ""
        }
    }

    /// Alle deutschen Stimmen auf diesem iPhone.
    static var germanVoices: [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("de") }
            .sorted { $0.name < $1.name }
    }

    /// Bekannte männliche deutsche iOS-Stimmen zuerst.
    static func preferredMaleGermanVoice() -> AVSpeechSynthesisVoice? {
        let voices = germanVoices
        let maleNames = ["markus", "martin", "stefan", "yannick", "jonas", "lukas", "felix", "max"]
        for name in maleNames {
            if let voice = voices.first(where: { $0.name.lowercased().contains(name) }) {
                return voice
            }
        }
        // Weibliche Namen aussortieren, dann erste übrige deutsche Stimme.
        let femaleNames = ["anna", "petra", "katja", "sara", "julia", "helena", "marie", "laura"]
        if let voice = voices.first(where: { v in !femaleNames.contains(where: { v.name.lowercased().contains($0) }) }) {
            return voice
        }
        return voices.first ?? AVSpeechSynthesisVoice(language: "de-DE")
    }

    var currentVoiceName: String {
        if let voice = AVSpeechSynthesisVoice(identifier: selectedVoiceID) {
            return voice.name
        }
        return SpeechManager.preferredMaleGermanVoice()?.name ?? "Deutsche Stimme"
    }

    /// Text in der Leiste anzeigen und (wenn erlaubt) vorlesen.
    func say(_ text: String, speak: Bool = true) {
        currentText = text
        guard speak, autoSpeak else { return }
        speakNow(text)
    }

    func speakNow(_ text: String) {
        currentText = text
        synthesizer.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(identifier: selectedVoiceID)
            ?? SpeechManager.preferredMaleGermanVoice()
        utterance.rate = Float(rate)
        utterance.pitchMultiplier = 0.95
        utterance.volume = 1.0
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
    }

    func testVoice() {
        speakNow("Hallo Benedict. Ich bin deine männliche deutsche Stimme. Gemeinsam wirst du jeden Tag besser im Schach.")
    }

    // MARK: AVSpeechSynthesizerDelegate

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.isSpeaking = false }
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        DispatchQueue.main.async { self.isSpeaking = false }
    }
}
