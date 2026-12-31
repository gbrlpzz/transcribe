import AVFoundation
import Carbon
import Foundation
import TranscribeCore

// What the menu-bar app leans on around the recognizer: hotkey parsing,
// session start, microphone changes, permissions, updates.
enum AppSafetyTests {

    // MARK: Hotkey

    static func everyLetterAndDigitMapsToItsOwnKey() throws {
        let codes: [String: Int] = [
            "a": kVK_ANSI_A, "b": kVK_ANSI_B, "c": kVK_ANSI_C, "d": kVK_ANSI_D, "e": kVK_ANSI_E,
            "f": kVK_ANSI_F, "g": kVK_ANSI_G, "h": kVK_ANSI_H, "i": kVK_ANSI_I, "j": kVK_ANSI_J,
            "k": kVK_ANSI_K, "l": kVK_ANSI_L, "m": kVK_ANSI_M, "n": kVK_ANSI_N, "o": kVK_ANSI_O,
            "p": kVK_ANSI_P, "q": kVK_ANSI_Q, "r": kVK_ANSI_R, "s": kVK_ANSI_S, "t": kVK_ANSI_T,
            "u": kVK_ANSI_U, "v": kVK_ANSI_V, "w": kVK_ANSI_W, "x": kVK_ANSI_X, "y": kVK_ANSI_Y,
            "z": kVK_ANSI_Z, "0": kVK_ANSI_0, "1": kVK_ANSI_1, "2": kVK_ANSI_2, "3": kVK_ANSI_3,
            "4": kVK_ANSI_4, "5": kVK_ANSI_5, "6": kVK_ANSI_6, "7": kVK_ANSI_7, "8": kVK_ANSI_8,
            "9": kVK_ANSI_9,
        ]
        let wrong = codes.filter { KeyCombo.parse("ctrl+\($0.key)")?.keyCode != UInt32($0.value) }.keys.sorted()
        try require(wrong.isEmpty, "wrong key codes: \(wrong.joined())")
    }

    static func hotkeyParsesModifiersAndRejectsUnknownKeys() throws {
        let combo = KeyCombo.parse("Ctrl+Option+Space")
        try requireEqual(combo?.keyCode, UInt32(kVK_Space))
        try requireEqual(combo?.modifiers, UInt32(controlKey | optionKey))
        try require(KeyCombo.parse("ctrl+é") == nil && KeyCombo.parse("ctrl+[") == nil && KeyCombo.parse("ctrl") == nil)
    }

    // MARK: Dictation session

    /// A microphone under the test's control.
    final class FakeMicrophone: DictationAudioSource, @unchecked Sendable {
        var unavailable = false
        var starts = 0, stops = 0
        let rawFormat = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 1)
        var lose: (() -> Void)?
        func start(sink: @escaping @Sendable (AVAudioPCMBuffer) -> Void,
                   onLost: @escaping @Sendable () -> Void) throws {
            starts += 1
            lose = onLost
            if unavailable { throw DictationError.microphoneUnavailable }
        }
        func stop() { stops += 1 }
    }

    @MainActor static func failedStartLeavesTheEngineReadyForTheNext() throws {
        let microphone = FakeMicrophone()
        let engine = SpeechDictationEngine(audioSource: microphone)
        microphone.unavailable = true
        do { try engine.start(localeSetting: "en-US"); throw fail("start must report the missing microphone") }
        catch DictationError.microphoneUnavailable {}
        try require(!engine.isActive, "a session that never started is not active")
        try requireEqual(microphone.stops, 1, "a half-started source is released")
        microphone.unavailable = false
        try engine.start(localeSetting: "en-US")
        try requireEqual(microphone.starts, 2, "the next dictation opens the microphone")
        engine.cancel()
    }

    @MainActor static func losingTheMicrophoneIsReported() async throws {
        let microphone = FakeMicrophone()
        let engine = SpeechDictationEngine(audioSource: microphone)
        var lost = false
        engine.onInputLost = { lost = true }
        try engine.start(localeSetting: "en-US")
        microphone.lose?()
        for _ in 0..<100 where !lost { try await Task.sleep(for: .milliseconds(5)) }
        try require(lost, "the app must hear about it")
        engine.cancel()
    }

    /// Plays files one after the other, each in its own format — what the
    /// pipeline sees when another microphone takes over.
    final class SwitchingMicrophone: DictationAudioSource, @unchecked Sendable {
        let files: [AVAudioFile], rewinds: Bool
        init(_ files: [AVAudioFile], rewinds: Bool = false) { self.files = files; self.rewinds = rewinds }
        var rawFormat: AVAudioFormat? { files[0].processingFormat }
        func start(sink: @escaping @Sendable (AVAudioPCMBuffer) -> Void,
                   onLost: @escaping @Sendable () -> Void) throws {
            for file in files {
                if rewinds { file.framePosition = 0 }
                while let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: 4096),
                      (try? file.read(into: buffer)) != nil, buffer.frameLength > 0 { sink(buffer) }
            }
        }
        func stop() {}
    }

    /// Synthesized English clips, for tests that need the real recognizer.
    @MainActor static func withSpeech(_ clips: [(text: String, rate: Int)],
                                      _ body: @MainActor ([URL]) async throws -> Void) async throws {
        let service = SystemLocaleAssetService()
        guard let english = await service.canonical(Locale(identifier: "en-US")),
              await service.functionalProbe(english) else { throw TestSkipped("en-US assets absent") }
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("speech-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        try await body(clips.enumerated().map { index, clip in
            let url = dir.appendingPathComponent("\(index).wav")
            try Process.run(URL(fileURLWithPath: "/usr/bin/say"), arguments: [
                "-v", "Samantha", "-o", url.path, "--data-format=LEI16@\(clip.rate)", clip.text]).waitUntilExit()
            return url
        })
    }

    @MainActor static func live_dictationSurvivesAMicrophoneChange() async throws {
        try await withSpeech([("The first microphone heard a yellow bicycle.", 48_000),
                              ("The second microphone heard a purple elephant.", 16_000)]) { clips in
            let engine = SpeechDictationEngine(audioSource: SwitchingMicrophone(try clips.map { try AVAudioFile(forReading: $0) }))
            try engine.start(localeSetting: "en-US")
            let text = try await engine.finish().get().lowercased()
            try require(text.contains("bicycle") && text.contains("elephant"), "both halves: \(text)")
        }
    }

    /// Esc, then dictate again at once: whatever the cancelled session was in
    /// the middle of — setting up, or transcribing — must not reach the new one.
    @MainActor static func live_aCancelledSessionNeverTouchesTheNext() async throws {
        try await withSpeech([("A yellow bicycle.", 48_000)]) { clips in
            let engine = SpeechDictationEngine(audioSource: SwitchingMicrophone([try AVAudioFile(forReading: clips[0])], rewinds: true))
            for (cycle, delay) in [0, 5, 20, 60, 150, 400].enumerated() {
                try engine.start(localeSetting: "en-US")
                try await Task.sleep(for: .milliseconds(delay))
                let stopped = cycle % 2 == 0 ? Task { await engine.finish() } : nil
                await Task.yield()
                engine.cancel()
                try engine.start(localeSetting: "en-US")
                if case .success(let text)? = await stopped?.value { throw fail("cancelled, yet returned “\(text)”") }
                try require(engine.isActive, "cycle \(cycle): the new session was torn down")
                let text = try await engine.finish().get().lowercased()
                try require(text.contains("bicycle"), "cycle \(cycle): “\(text)”")
            }
        }
    }

    static func theAlertNamesThePermissionThatIsMissing() async throws {
        let yes = { () async -> Bool in true }, no = { () async -> Bool in false }
        try requireEqual(await SpeechPermissions.firstMissing(microphone: yes, speech: yes), nil)
        try requireEqual(await SpeechPermissions.firstMissing(microphone: no, speech: yes), .microphone)
        try requireEqual(await SpeechPermissions.firstMissing(microphone: yes, speech: no), .speech)
        try requireEqual(await SpeechPermissions.firstMissing(microphone: no, speech: no), .microphone, "asked first")
    }

    // MARK: Updates

    /// A signed app bundle in `dir`; ad-hoc, so its requirement is its own hash.
    static func bundle(_ name: String, in dir: URL, version: String, sign: Bool = true) throws -> URL {
        let app = dir.appendingPathComponent(name + ".app"), macOS = app.appendingPathComponent("Contents/MacOS")
        try FileManager.default.createDirectory(at: macOS, withIntermediateDirectories: true)
        try FileManager.default.copyItem(atPath: "/usr/bin/true", toPath: macOS.appendingPathComponent("T").path)
        let plist = ["CFBundleExecutable": "T", "CFBundleIdentifier": "test.t", "CFBundleShortVersionString": version]
        try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
            .write(to: app.appendingPathComponent("Contents/Info.plist"))
        let tool = Process()
        tool.executableURL = URL(fileURLWithPath: "/usr/bin/codesign")
        tool.arguments = sign ? ["--force", "--sign", "-", app.path] : ["--remove-signature", app.path]
        tool.standardError = FileHandle.nullDevice
        try tool.run(); tool.waitUntilExit()
        try requireEqual(tool.terminationStatus, 0, "codesign")
        return app
    }

    static func updateMustBeIntactAndFromTheSameSigner() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("signer-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: dir) }
        let running = try bundle("Running", in: dir, version: "1")
        let same = dir.appendingPathComponent("Same.app")
        try FileManager.default.copyItem(at: running, to: same)
        try require(UpdateGuard.sameSigner(same, as: running), "the same signature is accepted")
        try require(!UpdateGuard.sameSigner(try bundle("Other", in: dir, version: "2"), as: running), "another signature")
        try require(!UpdateGuard.sameSigner(try bundle("Bare", in: dir, version: "1", sign: false), as: running), "no signature")
        try Data("changed".utf8).write(to: same.appendingPathComponent("Contents/Info.plist"))
        try require(!UpdateGuard.sameSigner(same, as: running), "altered after signing")
    }

    @MainActor static func updateWaitsUntilNothingIsRunning() async throws {
        var checks = 0
        await UpdateGuard.idle(poll: .milliseconds(1)) { checks += 1; return checks < 4 }
        try requireEqual(checks, 4, "polls until idle, then returns")
    }

    static var allTests: [(String, TestCase)] {
        [
            ("everyLetterAndDigitMapsToItsOwnKey", everyLetterAndDigitMapsToItsOwnKey),
            ("hotkeyParsesModifiersAndRejectsUnknownKeys", hotkeyParsesModifiersAndRejectsUnknownKeys),
            ("failedStartLeavesTheEngineReadyForTheNext", failedStartLeavesTheEngineReadyForTheNext),
            ("losingTheMicrophoneIsReported", losingTheMicrophoneIsReported),
            ("live_dictationSurvivesAMicrophoneChange", live_dictationSurvivesAMicrophoneChange),
            ("live_aCancelledSessionNeverTouchesTheNext", live_aCancelledSessionNeverTouchesTheNext),
            ("theAlertNamesThePermissionThatIsMissing", theAlertNamesThePermissionThatIsMissing),
            ("updateMustBeIntactAndFromTheSameSigner", updateMustBeIntactAndFromTheSameSigner),
            ("updateWaitsUntilNothingIsRunning", updateWaitsUntilNothingIsRunning),
        ]
    }
}
