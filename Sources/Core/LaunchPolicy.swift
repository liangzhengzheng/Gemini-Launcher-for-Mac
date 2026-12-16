import Foundation

enum LaunchPolicy {
    enum Entry { case settings, activate, prepare }
    enum Action: Equatable { case report, saveOnly, activate, launch }

    static func entry(settings: Bool, running: Bool, needsSetup: Bool = false, repeated: Bool = false) -> Entry {
        if settings || needsSetup || repeated { return .settings }
        return running ? .activate : .prepare
    }

    static func finish(testing: Bool, report: ProbeReport, saveOnly: Bool, running: Bool,
                       configuration: LauncherConfiguration, endpoint: ProxyEndpoint,
                       current: ProxySnapshot) throws -> Action {
        if testing || !report.ready { return .report }
        guard try current.select(configuration) == endpoint else { throw LauncherError.systemChanged }
        if saveOnly { return .saveOnly }
        return running ? .activate : .launch
    }
}
