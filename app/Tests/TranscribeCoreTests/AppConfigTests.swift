import Foundation
import TranscribeCore

enum AppConfigTests {
    @MainActor static func legacyMinimalJSONGetsDefaultsForMissingKeys() throws {
        let json = #"{"hotkey":"ctrl+x","port":9999}"#
        let cfg = try JSONDecoder().decode(AppConfig.self, from: Data(json.utf8))
        try requireEqual(cfg.hotkey, "ctrl+x")
        try requireEqual(cfg.locale, nil as String?)
    }

    @MainActor static func unknownKeysIgnored() throws {
        let json = #"{"hotkey":"a","bogus_key":[1,2],"another":null}"#
        let cfg = try JSONDecoder().decode(AppConfig.self, from: Data(json.utf8))
        try requireEqual(cfg.hotkey, "a")
    }

    @MainActor static func roundTripPreservesAllKeys() throws {
        var cfg = AppConfig()
        cfg.locale = "it-IT"
        cfg.vocabulary = ["Gabriele Pizzi", "Kubernetes"]
        let data = try JSONEncoder().encode(cfg)
        let back = try JSONDecoder().decode(AppConfig.self, from: data)
        try requireEqual(back, cfg, "Codable round trip")
    }

    @MainActor static func autoLocaleSemantics() throws {
        try require(AppConfig().isLocaleAuto, "nil = auto (§5.4/R42)")
        var cfg = AppConfig()
        cfg.locale = "auto"
        try require(cfg.isLocaleAuto)
        cfg.locale = "AUTO"
        try require(cfg.isLocaleAuto)
        cfg.locale = "de-CH"
        try require(!cfg.isLocaleAuto, "explicit BCP-47 pins the language")
    }

    @MainActor static func transcribeHomeOverrideHonored() throws {
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("lgg-home-\(UUID().uuidString)", isDirectory: true)
        setenv("TRANSCRIBE_HOME", tmp.path, 1)
        defer { unsetenv("TRANSCRIBE_HOME") }
        try requireEqual(AppConfig.configURL().standardizedFileURL.path,
                         tmp.appendingPathComponent("config.json").standardizedFileURL.path,
                         "config.py default_home parity")
        // save/load round trip through the overridden location.
        var cfg = AppConfig(); cfg.locale = "es-MX"
        try cfg.save()
        try requireEqual(AppConfig.load().locale, "es-MX")
        try? FileManager.default.removeItem(at: tmp)
    }

    /// Runs `body` against a config.json holding `json`.
    static func withConfig(_ json: String, _ body: () throws -> Void) throws {
        let home = FileManager.default.temporaryDirectory.appendingPathComponent("config-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
        setenv("TRANSCRIBE_HOME", home.path, 1)
        defer { unsetenv("TRANSCRIBE_HOME"); try? FileManager.default.removeItem(at: home) }
        try Data(json.utf8).write(to: AppConfig.configURL())
        try body()
    }

    @MainActor static func savingTheLanguageKeepsEverythingElseInTheFile() throws {
        try withConfig(#"{"hotkey":"ctrl+x","vocabulary":["Kubernetes"],"mine":1}"#) {
            try AppConfig.saveLocale("de-DE")
            try requireEqual(AppConfig.load(), AppConfig(hotkey: "ctrl+x", locale: "de-DE", vocabulary: ["Kubernetes"]))
            try require(String(contentsOf: AppConfig.configURL(), encoding: .utf8).contains("mine"), "unknown keys survive")
            try AppConfig.saveLocale(nil)
            try require(AppConfig.load().isLocaleAuto, "nil goes back to Auto")
        }
    }

    @MainActor static func savingTheLanguageNeverOverwritesAFileItCannotRead() throws {
        let typo = #"{"vocabulary":["Kubernetes",}"#
        try withConfig(typo) {
            do { try AppConfig.saveLocale("de-DE"); throw fail("must report the unreadable file") }
            catch is TestFailure { throw fail("must report the unreadable file") } catch {}
            try requireEqual(String(contentsOf: AppConfig.configURL(), encoding: .utf8), typo)
        }
    }

    static var allTests: [(String, TestCase)] {
        [
            ("legacyMinimalJSONGetsDefaultsForMissingKeys", legacyMinimalJSONGetsDefaultsForMissingKeys),
            ("unknownKeysIgnored", unknownKeysIgnored),
            ("roundTripPreservesAllKeys", roundTripPreservesAllKeys),
            ("autoLocaleSemantics", autoLocaleSemantics),
            ("transcribeHomeOverrideHonored", transcribeHomeOverrideHonored),
            ("savingTheLanguageKeepsEverythingElseInTheFile", savingTheLanguageKeepsEverythingElseInTheFile),
            ("savingTheLanguageNeverOverwritesAFileItCannotRead", savingTheLanguageNeverOverwritesAFileItCannotRead),
        ]
    }
}
