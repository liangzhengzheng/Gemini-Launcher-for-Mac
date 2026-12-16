import Foundation

@main
struct CoreTests {
    static func main() throws {
        var count = 0
        func check(_ condition: Bool, _ name: String) {
            guard condition else { fatalError("Failed: \(name)") }
            count += 1
        }
        func rejected<T>(_ reason: LauncherError, _ body: () throws -> T) {
            do { _ = try body(); fatalError("Expected \(reason)") }
            catch { check(error as? LauncherError == reason, "\(error) vs \(reason)") }
        }
        let a = try ProxyEndpoint("127.0.0.1", "8080")
        let b = try ProxyEndpoint("localhost", "8888")
        check(b.address == "127.0.0.1:8888", "canonical address")
        for name in ["", "::1", "10.0.0.1", "127.0.0.1/abc", "http://localhost", "user@localhost", "127.0.0.1\u{0}bad"] {
            rejected(.invalidHost) { try ProxyEndpoint(name, "8080") }
        }
        for number in ["0", "-1", "+1", "65536", "", "2.2", "1\n"] {
            rejected(.invalidPort) { try ProxyEndpoint("localhost", number) }
        }
        for number in ["1","65535"] { check(try ProxyEndpoint("127.0.0.2", number).port == UInt16(number), "valid boundary") }
        let suite = "org.geminilauncher.tests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = ConfigurationStore(defaults)
        check(try store.load() == .automatic, "default")
        check(store.needsSetup, "reading preferences does not acknowledge first run")
        check(LaunchPolicy.entry(settings: false, running: true, needsSetup: true) == .settings, "first launch with existing instance")
        check(LaunchPolicy.entry(settings: false, running: false, needsSetup: true) == .settings, "first launch")
        check(LaunchPolicy.entry(settings: false, running: true, repeated: true) == .settings, "second open")
        let now = Date()
        store.armQuickReopen(at: now)
        check(store.takeQuickReopen(at: now.addingTimeInterval(3)), "quick reopen")
        check(!store.takeQuickReopen(at: now.addingTimeInterval(3)), "consume gesture")
        store.armQuickReopen(at: now)
        check(!store.takeQuickReopen(at: now.addingTimeInterval(5)), "expired gesture")
        store.armQuickReopen(at: now)
        check(!store.takeQuickReopen(at: now.addingTimeInterval(-1)), "clock shift")
        try store.save(.automatic)
        check(!store.needsSetup, "explicit save completes setup")
        try store.save(.manual(b))
        check(try store.load() == .manual(b), "manual round trip")
        store.record("key", endpoint: a)
        try store.save(.automatic)
        check(try store.load().manualEndpoint == nil && store.previous == a, "reset does not reuse history")
        defaults.set(Data(#"{"schemaVersion":2}"#.utf8), forKey: "configuration")
        rejected(.newerConfiguration) { try store.save(.automatic) }
        for bad in ["oops", #"{"schemaVersion":1,"mode":"manual"}"#,
                    #"{"schemaVersion":1,"mode":"manual","manualEndpoint":{"host":"bad","port":80}}"#] {
            defaults.set(Data(bad.utf8), forKey: "configuration")
            rejected(.invalidConfiguration) { try store.load() }
        }
        try store.save(.automatic)
        let https: [String: Any] = ["HTTPSEnable": 1, "HTTPSProxy": a.host, "HTTPSPort": 8080]
        let socks: [String: Any] = ["SOCKSEnable": 1, "SOCKSProxy": b.host, "SOCKSPort": 8888]
        func resolve(_ dict: [String: Any]) -> ProxySnapshot {
            SystemProxyResolver.resolve(dict as CFDictionary)
        }
        let normal = resolve(https)
        check(try normal.select(.automatic) == a, "A: automatic")
        check(try normal.select(.manual(a)) == a, "matching manual")
        rejected(.noSystemProxy) { try resolve([:]).select(.manual(a)) }
        rejected(.conflict) { try normal.select(.manual(b)) }
        let split = resolve(https.merging(socks) { $1 })
        check(try split.select(.automatic) == a, "E: HTTPS before SOCKS")
        rejected(.unsupportedProxy) { try resolve(socks).select(.automatic) }
        rejected(.pac) { try resolve(["ProxyAutoConfigEnable": 1, "ProxyAutoConfigURLString": "http://localhost/sample.pac"]).select(.automatic) }
        rejected(.pac) { try resolve(["ProxyAutoDiscoveryEnable": 1]).select(.automatic) }
        var exceptions = https
        exceptions["ExceptionsList"] = [Service.authentication.rawValue]
        rejected(.directException) { try resolve(exceptions).select(.automatic) }
        rejected(.multipleRoutes) {
            try ProxySnapshot(routes: [.authentication:[.http(a)], .models:[.http(b)], .tasks:[.http(a)]]).select(.automatic)
        }
        rejected(.directException) {
            try ProxySnapshot(routes: [.authentication:[.direct,.http(a)], .models:[.http(a)], .tasks:[.http(a)]]).select(.automatic)
        }
        let env = LaunchEnvironment.variables(b)
        check(env.count == 8, "environment count")
        for key in ["HTTP_PROXY","HTTPS_PROXY","http_proxy","https_proxy","grpc_proxy"] {
            check(env[key] == "http://127.0.0.1:8888", key)
        }
        for key in ["NO_PROXY","no_proxy","no_grpc_proxy"] {
            check(env[key] == "localhost,127.0.0.1,::1", key)
        }
        check(LaunchEnvironment.arguments == ["-app_enableProxyResolver", "<7b2264656661756c7456616c7565223a7b225f30223a747275657d7d>"], "resolver encoding")
        let cases: [(Int32,Int,Int,ProbeResult)] = [
            (0,200,404,.reachable), (0,200,401,.reachable), (0,200,200,.reachable),
            (0,0,200,.tunnelFailed), (7,0,0,.unavailable), (56,407,0,.authenticationRequired),
            (56,502,0,.tunnelFailed), (60,200,0,.tlsFailed), (28,0,0,.timeout),
            (0,200,302,.unexpectedResponse), (0,200,429,.rateLimited), (0,200,503,.unexpectedResponse)
        ]
        for (exitCode, tunnel, status, expected) in cases {
            check(ConnectivityProbe.classify(exit: exitCode, tunnel: tunnel, status: status) == expected, expected.rawValue)
        }
        check(!ProbeReport(listening: true).ready, "TCP alone insufficient")
        check(ProbeReport(listening: true, results: [.authentication:.reachable,.models:.reachable,.tasks:.timeout]).ready, "optional service")
        check(ConnectivityProbe.classify(exit: 0, tunnel: 200, status: 200, html: true) == .unexpectedResponse, "HTML intercept")
        check(LaunchPolicy.entry(settings: true, running: true) == .settings, "Option takes priority")
        check(LaunchPolicy.entry(settings: false, running: true) == .activate, "existing instance")
        check(LaunchPolicy.entry(settings: false, running: false) == .prepare, "cold launch")
        let ready = ProbeReport(listening: true, results: [.authentication:.reachable,.models:.reachable])
        func action(_ testing: Bool, _ save: Bool, _ running: Bool, _ report: ProbeReport,
                    _ endpoint: ProxyEndpoint) throws -> LaunchPolicy.Action {
            try LaunchPolicy.finish(testing: testing, report: report, saveOnly: save, running: running,
                                    configuration: .automatic, endpoint: endpoint, current: normal)
        }
        check(try action(true,false,false,ready,b) == .report, "test only")
        check(try action(false,false,false,ProbeReport(listening: false),a) == .report, "failed probe")
        check(try action(false,true,false,ready,a) == .saveOnly, "save only after instance exited")
        check(try action(false,false,true,ready,a) == .activate, "launch race")
        check(try action(false,false,false,ready,a) == .launch, "handoff")
        rejected(.systemChanged) { try action(false,false,false,ready,b) }
        print("PASS: \(count) offline assertions")
    }
}
