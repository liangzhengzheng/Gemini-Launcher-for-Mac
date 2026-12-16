import AppKit
import Security

@MainActor
enum Gemini {
    static let id = "com.google.GeminiMacOS"
    static func locate() throws -> URL {
        var paths = [URL(fileURLWithPath: "/Applications/Gemini.app"),
                     FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Applications/Gemini.app")]
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: id) { paths.append(url) }
        var found = false
        for url in paths where FileManager.default.fileExists(atPath: url.path) {
            found = true
            guard let bundle = Bundle(url: url), bundle.bundleIdentifier == id,
                  let exe = bundle.executableURL, FileManager.default.isExecutableFile(atPath: exe.path),
                  verified(url) else { continue }
            return url
        }
        throw found ? LauncherError.invalidGeminiBundle : LauncherError.geminiNotFound
    }
    static func verified(_ url: URL) -> Bool {
        let rule = #"identifier "com.google.GeminiMacOS" and anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] exists and certificate leaf[field.1.2.840.113635.100.6.1.13] exists and certificate leaf[subject.OU] = EQHXZ8M8AV"#
        var code: SecStaticCode?
        var requirement: SecRequirement?
        let flags = SecCSFlags(rawValue: 0)
        guard SecStaticCodeCreateWithPath(url as CFURL, flags, &code) == errSecSuccess, let code,
              SecRequirementCreateWithString(rule as CFString, flags, &requirement) == errSecSuccess,
              let requirement else { return false }
        return SecStaticCodeCheckValidity(code, SecCSFlags(rawValue: kSecCSDoNotValidateResources), requirement) == errSecSuccess
    }
    static var running: NSRunningApplication? {
        NSRunningApplication.runningApplications(withBundleIdentifier: id).first { !$0.isTerminated }
    }
    static func key(_ app: NSRunningApplication, _ endpoint: ProxyEndpoint, _ config: LauncherConfiguration) -> String {
        "\(app.processIdentifier)-\(app.launchDate?.timeIntervalSince1970 ?? 0)-\(config.mode.rawValue)-\(endpoint.address)"
    }
    static func open(_ url: URL, endpoint: ProxyEndpoint) async throws -> NSRunningApplication {
        let options = NSWorkspace.OpenConfiguration()
        options.environment = LaunchEnvironment.variables(endpoint)
        options.arguments = LaunchEnvironment.arguments
        options.activates = true
        options.createsNewApplicationInstance = false
        do { return try await NSWorkspace.shared.openApplication(at: url, configuration: options) }
        catch { throw LauncherError.launchFailed }
    }
}
