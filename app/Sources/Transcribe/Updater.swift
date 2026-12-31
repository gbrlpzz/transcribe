import Foundation
import TranscribeCore

/// Lean full-auto updater: on launch the app checks GitHub for a newer
/// release, downloads it, swaps the bundle and relaunches. Silent — failures
/// NSLog and the app simply keeps running. Relaunching is the manual check.
enum Updater {
    static let currentVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"

    private struct Release: Decodable {
        struct Asset: Decodable { let name: String, browser_download_url: URL }
        let tag_name: String, assets: [Asset]
    }

    /// Set on the relaunch after a swap that did not land, so a bundle that
    /// cannot be replaced is not downloaded and retried in a loop.
    private static let skipFlag = "--no-update"

    /// Check once; install if newer, as soon as `isBusy` turns false.
    static func run(isBusy: @escaping @MainActor @Sendable () -> Bool) async {
        // The bundle that is running, wherever it lives; a bare `swift run`
        // binary has none to replace.
        let app = Bundle.main.bundleURL, staged = app.appendingPathExtension("new")
        guard app.pathExtension == "app", !CommandLine.arguments.contains(skipFlag) else { return }
        do {
            let latest = URL(string: "https://api.github.com/repos/gbrlpzz/transcribe/releases/latest")!
            let release = try JSONDecoder().decode(Release.self, from: await URLSession.shared.data(from: latest).0)
            let version = release.tag_name.trimmingCharacters(in: .letters)
            guard version.compare(currentVersion, options: .numeric) == .orderedDescending,
                  let zip = release.assets.first(where: { $0.name.hasSuffix(".zip") }) else { return }
            let archive = try await URLSession.shared.download(from: zip.browser_download_url).0
            defer { try? FileManager.default.removeItem(at: archive) }

            // Unpack beside the running bundle BEFORE anything is removed: if
            // that fails (read-only volume, no permission) nothing has changed.
            try? FileManager.default.removeItem(at: staged)
            try Process.run(URL(fileURLWithPath: "/usr/bin/ditto"), arguments: ["-xk", archive.path, staged.path])
                .waitUntilExit()
            guard UpdateGuard.sameSigner(staged.appendingPathComponent("Transcribe.app"), as: app) else {
                try? FileManager.default.removeItem(at: staged)
                return NSLog("Transcribe: update %@ not unpacked, or not signed like this app", version)
            }
            await UpdateGuard.idle(isBusy: isBusy)
            try swapAndRelaunch(app)
        } catch {
            NSLog("Transcribe: update failed (%@)", error.localizedDescription)
        }
    }

    /// Detached helper: waits for this process to exit, renames the staged app
    /// into place (the old one is only deleted once the new one sits there),
    /// and relaunches. $1 = our pid, $2 = bundle path, $3 = skip flag.
    private static func swapAndRelaunch(_ app: URL) throws {
        let script = """
        while kill -0 "$1" 2>/dev/null; do sleep 0.5; done
        if mv "$2" "$2.old" && mv "$2.new/Transcribe.app" "$2"; then
            rm -rf "$2.old" "$2.new"
            open "$2"
        else
            [ -d "$2" ] || mv "$2.old" "$2"
            rm -rf "$2.new"
            open "$2" --args "$3"
        fi
        """
        try Process.run(URL(fileURLWithPath: "/bin/sh"), arguments: [
            "-c", script, "sh", String(ProcessInfo.processInfo.processIdentifier), app.path, skipFlag])
        exit(0)
    }
}
