import AppKit

if CommandLine.arguments.contains("--check") || CommandLine.arguments.contains("--inspect") {
    let offline = CommandLine.arguments.contains("--inspect")
    Task { @MainActor in
        do {
            _ = try Gemini.locate()
            print("Gemini identity: verified")
            let snapshot = SystemProxyResolver.snapshot()
            for service in Service.allCases {
                print("\(service.rawValue): \(snapshot.routes[service]?.map(\.label).joined(separator: ", ") ?? "Unknown")")
            }
            let endpoint = try snapshot.select(ConfigurationStore().load())
            print("Selected endpoint: \(endpoint.address)")
            if offline { exit(0) }
            let report = await ConnectivityProbe.run(endpoint, full: true)
            print("TCP listening: \(report.listening)")
            for service in Service.allCases {
                print("\(service.rawValue): \(report.results[service]?.rawValue ?? "notTested")")
            }
            print("Gemini authentication, model use and traffic path: not tested")
            exit(report.ready ? 0 : 1)
        } catch {
            print("Check failed: \(error)")
            exit(1)
        }
    }
    dispatchMain()
}

let application = NSApplication.shared
let delegate = LaunchCoordinator()
application.delegate = delegate
application.setActivationPolicy(.accessory)
application.run()
