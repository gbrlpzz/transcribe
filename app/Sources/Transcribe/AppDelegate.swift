import AppKit
import ServiceManagement
import Speech
import TranscribeCore
import TranscribeCLI

/// The menu-bar app: hotkey, pill, paste, file queue. Everything here and the
/// dictation engine run on the main actor, so the wiring stays synchronous.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private let pill = DictationPill()
    private let filePill = DictationPill()
    private let localeManager = LocaleManager()
    private lazy var engine = SpeechDictationEngine(localeManager: localeManager)
    private var config = AppConfig.load()

    private enum LiveState { case idle, recording, transcribing }
    private var liveState: LiveState = .idle
    private var liveCancelled = false
    private var escapeMonitors: [Any] = []

    private var ready = false
    private var fileQueue: [URL] = []
    private var activeFile: URL?
    private var fileTask: Task<Void, Never>?
    /// A file finished and its check mark has not been shown yet.
    private var fileDone = false

    private let setupItem = NSMenuItem(title: "Enable Accessibility to Paste…", action: #selector(openSetup), keyEquivalent: "")
    private let languageMenu = NSMenu()
    private var languages: [(id: String, title: String)] = []
    private var autoTitle = "Auto"

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Launch at login: first registration asks once (Login Items); later
        // launches are idempotent no-ops, silent if the user opted out.
        try? SMAppService.mainApp.register()
        engine.onFailure = { [weak self] message in
            self?.endDictation()
            self?.presentAlert("Dictation Unavailable", message)
        }
        engine.onInputLost = { [weak self] in self?.stopDictation() }   // keep what was said
        pill.levelProvider = { [weak self] in self?.engine.level ?? 0 }
        pill.onCancel = { [weak self] in self?.cancelDictation() }
        filePill.onCancel = { [weak self] in self?.cancelFiles() }
        pill.onHidden = { [weak self] in self?.refreshHUD() }
        filePill.onHidden = pill.onHidden
        setupStatusItem()
        setupHotKey()
        Task {
            await localeManager.bootstrap(keeping: [config.locale])
            await localeManager.installMissingAutoLocales()
        }
        // Silent unless updating, and never under a running job.
        Task { await Updater.run { [weak self] in self?.isBusy ?? false } }
        ready = true
        startNextFile()
    }

    /// Finder and the Quick Action hand files over as open-file events; on a
    /// cold launch they arrive first and wait in the queue.
    func application(_ application: NSApplication, open urls: [URL]) {
        fileQueue += urls.filter(\.isFileURL)
        startNextFile()
    }

    /// A pill stays up until after its paste, so it covers that moment too.
    private var isBusy: Bool {
        liveState != .idle || activeFile != nil || pill.isVisible || filePill.isVisible || NSApp.modalWindow != nil
    }

    // MARK: - Status item & menu

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = NSImage(systemSymbolName: "mic", accessibilityDescription: "Transcribe")

        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false
        setupItem.target = self
        menu.addItem(setupItem)
        menu.addItem(withTitle: "Language", action: nil, keyEquivalent: "").submenu = languageMenu
        menu.addItem(.separator())
        menu.addItem(withTitle: "About Transcribe", action: #selector(showAbout), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Quit Transcribe", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem.menu = menu
        refreshHUD()

        // The supported set is fixed for the life of the process.
        Task {
            let locales = await SpeechTranscriber.supportedLocales
            // Auto names the languages it listens for: "Auto (English, German, Italian)".
            let auto = LocaleManager.autoLocales(preferred: LocaleManager.preferredLocales(), supported: locales)
                .compactMap { $0.language.languageCode.flatMap { Locale.current.localizedString(forLanguageCode: $0.identifier) } }
            if !auto.isEmpty { autoTitle = "Auto (\(auto.joined(separator: ", ")))" }
            languages = locales.map(LocaleManager.bcp47)
                .map { (id: $0, title: Locale.current.localizedString(forIdentifier: $0) ?? $0) }
                .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
        }
    }

    func menuWillOpen(_ menu: NSMenu) {
        setupItem.isHidden = AXIsProcessTrusted()
        let selected = config.isLocaleAuto ? "auto" : config.locale?.lowercased()
        languageMenu.removeAllItems()
        for (id, title) in [("auto", autoTitle)] + languages {
            let item = languageMenu.addItem(withTitle: title, action: #selector(selectLanguage(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = id
            item.state = id == selected ? .on : .off
            if id == "auto" { languageMenu.addItem(.separator()) }
        }
    }

    @objc private func selectLanguage(_ item: NSMenuItem) {
        let id = item.representedObject as? String
        config.locale = id == "auto" ? nil : id
        do { try AppConfig.saveLocale(config.locale) } catch {
            presentAlert("Language Not Saved",
                         "config.json has a mistake in it, so it was left as it is. The language applies until you quit.",
                         button: "Show config.json", action: showConfig)
        }
    }

    @objc private func openSetup() { openPrivacySettings("Accessibility") }

    @objc private func showAbout() { presentAlert("Transcribe \(Updater.currentVersion)", "") }

    private func setupHotKey() {
        guard let combo = KeyCombo.parse(config.hotkey) else {
            return NSLog("Transcribe: could not parse hotkey %@", config.hotkey)
        }
        // Tap-to-toggle: first tap starts recording, second tap stops and
        // transcribes. No press-and-hold, no accidental releases.
        let registered = HotKey.register(combo) { [weak self] in
            switch self?.liveState {
            case .idle: self?.startDictation()
            case .recording: self?.stopDictation()
            default: break
            }
        }
        if !registered {
            // Make sure there is a file to edit: defaults never touch disk.
            if !FileManager.default.fileExists(atPath: AppConfig.configURL().path) { try? config.save() }
            presentAlert("Hotkey Not Available",
                         "\(hotKeyLabel) is already in use by another app.\n\nSet \"hotkey\" in config.json (for example \"ctrl+option+space\"), then relaunch Transcribe.",
                         button: "Show config.json", action: showConfig)
        }
    }

    private var hotKeyLabel: String {
        let symbols = ["ctrl": "⌃", "control": "⌃", "option": "⌥", "alt": "⌥", "shift": "⇧", "cmd": "⌘", "command": "⌘"]
        return config.hotkey.split(separator: "+").map { symbols[$0.lowercased()] ?? $0.capitalized }.joined()
    }

    // MARK: - HUD

    /// Keep the two panels as one centered notch cluster. A file is a large
    /// pill by itself. Once live dictation joins, the live pill becomes medium
    /// on the left and the file pill becomes a circular activity indicator on
    /// the right.
    private func refreshHUD() {
        let file = activeFile != nil || fileDone
        let both = file && liveState != .idle
        statusItem.button?.contentTintColor = file ? .systemOrange : (liveState == .recording ? .systemRed : nil)
        statusItem.button?.toolTip = file
            ? "Transcribe — file transcription in progress"
            : "Transcribe — tap \(hotKeyLabel) to start and stop dictation"

        // The offsets keep the entire medium-pill + circle cluster centered.
        filePill.setPresentation(compact: both, circle: both, horizontalOffset: both ? 63 : 0)
        if let activeFile {
            filePill.show(.transcribing(fileName: activeFile.lastPathComponent))
        } else {
            filePill.show(fileDone ? .fileSuccess : .hidden)
            fileDone = false
        }

        pill.setPresentation(compact: file, horizontalOffset: file ? -18 : 0)
        switch liveState {
        case .recording: pill.show(.recording)
        case .transcribing: pill.show(.transcribing(fileName: nil))
        case .idle: pill.show(.hidden)
        }
    }

    // MARK: - Dictation

    private func startDictation() {
        liveCancelled = false
        Task {
            if let missing = await SpeechPermissions.firstMissing() {
                let (name, pane) = missing == .microphone
                    ? ("Microphone", "Microphone") : ("Speech Recognition", "SpeechRecognition")
                return presentAlert("\(name) Access Needed",
                                    "Allow Transcribe under \(name) in System Settings, then dictate again.",
                                    button: "Open System Settings") { self.openPrivacySettings(pane) }
            }
            do {
                // Re-read per dictation: vocabulary edits apply without a relaunch.
                try engine.start(localeSetting: config.locale, vocabulary: AppConfig.load().vocabulary)
                liveState = .recording
                refreshHUD()
                watchEscape()
                play("Pop")
            } catch {
                presentAlert("Can't Record", error.localizedDescription)
            }
        }
    }

    private func stopDictation() {
        guard liveState == .recording else { return }
        liveState = .transcribing
        refreshHUD()
        play("Tink")
        Task {
            let result = await engine.finish()
            // Cancelled: cancelDictation() has put everything away, and the
            // next dictation may already be recording.
            if liveCancelled { return }
            if case .failure(let error) = result, error is CancellationError { return }
            endDictation(keepPill: true)
            switch result {
            case .success(""):
                pill.show(.hidden)
            case .success(let text):
                // Without Accessibility the text waits on the pasteboard.
                Paste.copy(text)
                if AXIsProcessTrusted() { Paste.commandV() }
                pill.show(.success)
            case .failure(let error):
                pill.show(.hidden)
                presentAlert("Transcription Failed", error.localizedDescription)
            }
        }
    }

    private func cancelDictation() {
        guard liveState != .idle else { return }
        liveCancelled = true
        engine.cancel()
        endDictation()
        play("Blow")
    }

    /// `keepPill`: the caller shows the outcome in it.
    private func endDictation(keepPill: Bool = false) {
        liveState = .idle
        escapeMonitors.forEach(NSEvent.removeMonitor)
        escapeMonitors = []
        if !keepPill { refreshHUD() }
    }

    private func watchEscape() {
        let cancel = { [weak self] (event: NSEvent) -> Bool in
            guard event.keyCode == 53 /* Esc */ else { return false }
            DispatchQueue.main.async { self?.cancelDictation() }
            return true
        }
        escapeMonitors = [
            NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { _ = cancel($0) },
            NSEvent.addLocalMonitorForEvents(matching: .keyDown) { cancel($0) ? nil : $0 },
        ].compactMap { $0 }
    }

    // MARK: - Files

    private func startNextFile() {
        guard ready, activeFile == nil else { return }
        if !fileQueue.isEmpty {
            let url = fileQueue.removeFirst()
            activeFile = url
            fileTask = Task { await transcribe(url) }
        }
        refreshHUD()
    }

    private func transcribe(_ url: URL) async {
        do {
            try await TranscribeCLI.ensureSpeechAuthorized()
            let locales = try await TranscribeCLI.fileLocales(
                localeManager, pinned: config.isLocaleAuto ? nil : config.locale)
            let text = try await FileTranscriber.transcribe(
                url: url, locales: locales, vocabulary: AppConfig.load().vocabulary).text
            if Task.isCancelled { return }
            if !text.isEmpty {
                _ = try FileTranscriber.writeMarkdown(audioPath: url, text: text)
                fileDone = true
            }
        } catch {
            if Task.isCancelled { return }
            NSLog("Transcribe: file failed %@ — %@", url.path, String(describing: error))
        }
        activeFile = nil
        startNextFile()
    }

    private func cancelFiles() {
        fileTask?.cancel()
        activeFile = nil
        fileQueue = []
        fileDone = false
        refreshHUD()
        play("Blow")
    }

    // MARK: - Helpers

    private func play(_ sound: String) { NSSound(named: sound)?.play() }

    private func showConfig() { NSWorkspace.shared.activateFileViewerSelecting([AppConfig.configURL()]) }

    private func openPrivacySettings(_ pane: String) {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_\(pane)")!)
    }

    private func presentAlert(_ title: String, _ message: String, button: String? = nil, action: () -> Void = {}) {
        // Accessory apps are never frontmost on their own: without this the
        // alert opens behind whatever the user is typing into.
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = message
        alert.addButton(withTitle: button ?? "OK")
        if button != nil { alert.addButton(withTitle: "Later") }
        if alert.runModal() == .alertFirstButtonReturn { action() }
    }
}
