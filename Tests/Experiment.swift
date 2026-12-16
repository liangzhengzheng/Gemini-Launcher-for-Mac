import AppKit

// Isolated developer binary. Never included in the normal application build.
@main
struct Experiment {
    @MainActor static func main() async throws {
        let args = Array(CommandLine.arguments.dropFirst())
        guard args.count == 2 || args.count == 3 && args.last == "--launch",
              let group = args.first, ["B","C","D"].contains(group) else {
            print("Usage: experiment B|C|D PORT [--launch]")
            exit(2)
        }
        let endpoint = try ProxyEndpoint("127.0.0.1", args[1])
        let system = SystemProxyResolver.snapshot()
        switch group {
        case "B":
            guard try system.select(.automatic) == endpoint else { throw LauncherError.conflict }
        case "C":
            guard Service.allCases.allSatisfy({ system.routes[$0]?.first == .direct }) else { throw LauncherError.conflict }
        default:
            guard try system.select(.automatic) != endpoint else { throw LauncherError.conflict }
        }
        print("Group \(group), test endpoint \(endpoint.address), system \(system.summary)")
        guard args.last == "--launch" else { print("Dry run only"); return }
        guard Gemini.running == nil else { print("Existing instance. Aborted."); exit(1) }
        let target = try Gemini.locate()
        let report = await ConnectivityProbe.run(endpoint, full: true)
        guard report.ready, system == SystemProxyResolver.snapshot(), Gemini.running == nil else {
            print("Preconditions changed or probe failed. Aborted.")
            exit(1)
        }
        let options = NSWorkspace.OpenConfiguration()
        options.arguments = LaunchEnvironment.arguments
        options.createsNewApplicationInstance = false
        if group != "B" { options.environment = LaunchEnvironment.variables(endpoint) }
        let app = try await NSWorkspace.shared.openApplication(at: target, configuration: options)
        print("Handoff only. PID \(app.processIdentifier)")
    }
}
