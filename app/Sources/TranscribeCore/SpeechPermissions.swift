import AVFoundation
import Foundation
import Speech

/// TCC gate for the native lanes (design §6, np-G1).
///
/// Ordering matters: without speech-recognition authorization the analyzer
/// pipeline emits NOTHING — no results, no error, infinite wait (np-G1). Mic
/// first (preserves the 0.6.0 prompt UX), speech second, session last.
public enum SpeechPermissions {

    public static var microphoneStatus: AVAuthorizationStatus {
        AVCaptureDevice.authorizationStatus(for: .audio)
    }

    public static var speechStatus: SFSpeechRecognizerAuthorizationStatus {
        SFSpeechRecognizer.authorizationStatus()
    }

    public enum Permission: Equatable, Sendable { case microphone, speech }

    /// The first permission dictation lacks, asked for in np-G1 order when not
    /// determined; nil = good to go. Otherwise the caller must surface a
    /// visible, actionable state — never a silent stall.
    public static func firstMissing(microphone: () async -> Bool = requestMicrophone,
                                    speech: () async -> Bool = requestSpeech) async -> Permission? {
        guard await microphone() else { return .microphone }
        guard await speech() else { return .speech }
        return nil
    }

    // Both prompt only when the user has not decided yet.

    public static func requestMicrophone() async -> Bool {
        if microphoneStatus == .authorized { return true }
        return await withCheckedContinuation { cont in
            AVCaptureDevice.requestAccess(for: .audio) { ok in cont.resume(returning: ok) }
        }
    }

    public static func requestSpeech() async -> Bool {
        if speechStatus == .authorized { return true }
        return await withCheckedContinuation { cont in
            SFSpeechRecognizer.requestAuthorization { status in
                cont.resume(returning: status == .authorized)
            }
        }
    }
}
