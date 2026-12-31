import Foundation
import Security

/// What must hold before an update replaces the running app.
public enum UpdateGuard {
    /// `candidate` is intact and signed by whoever signed `running`: it meets
    /// the running app's designated requirement, the same test macOS applies
    /// before carrying the Microphone and Accessibility grants over.
    public static func sameSigner(_ candidate: URL, as running: URL) -> Bool {
        var old: SecStaticCode?, new: SecStaticCode?, requirement: SecRequirement?
        guard SecStaticCodeCreateWithPath(running as CFURL, [], &old) == errSecSuccess, let old,
              SecCodeCopyDesignatedRequirement(old, [], &requirement) == errSecSuccess, let requirement,
              SecStaticCodeCreateWithPath(candidate as CFURL, [], &new) == errSecSuccess, let new
        else { return false }
        return SecStaticCodeCheckValidity(new, SecCSFlags(rawValue: kSecCSStrictValidate), requirement) == errSecSuccess
    }

    /// Returns once nothing is running.
    @MainActor public static func idle(poll: Duration = .seconds(2), isBusy: @MainActor () -> Bool) async {
        while isBusy() { try? await Task.sleep(for: poll) }
    }
}
