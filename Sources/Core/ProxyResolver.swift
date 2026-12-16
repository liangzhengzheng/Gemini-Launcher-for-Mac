import Foundation
import CFNetwork

// Representative hosts from the installed client. They do not establish actual RPC routes.
enum Service: String, CaseIterable, Sendable {
    case authentication = "oauth2.googleapis.com"
    case models = "robinfrontend-pa.googleapis.com"
    case tasks = "webchannel-robinfrontend-pa.googleapis.com"
    var label: String {
        switch self {
        case .authentication: "登录"
        case .models: "模型候选"
        case .tasks: "任务候选"
        }
    }
    var url: URL { URL(string: "https://\(rawValue)/")! }
}

enum ProxyRoute: Equatable, Sendable {
    case http(ProxyEndpoint), socks, direct, pac, unsupported
    var label: String {
        switch self {
        case .http(let e): e.address
        case .socks: "SOCKS"
        case .direct: "DIRECT"
        case .pac: "PAC"
        case .unsupported: "Unsupported"
        }
    }
}

struct ProxySnapshot: Equatable, Sendable {
    let routes: [Service: [ProxyRoute]]
    var summary: String {
        let values = Service.allCases.map { routes[$0]?.first?.label ?? "Unknown" }
        return Set(values).count == 1 ? values[0] :
            zip(Service.allCases, values).map { "\($0.label) \($1)" }.joined(separator: " · ")
    }

    func select(_ config: LauncherConfiguration) throws -> ProxyEndpoint {
        let first = Service.allCases.map { routes[$0]?.first ?? .unsupported }
        if first.contains(.pac) { throw LauncherError.pac }
        if first.allSatisfy({ $0 == .direct }) { throw LauncherError.noSystemProxy }
        if first.contains(.direct) { throw LauncherError.directException }
        guard case .http(let endpoint) = first[0], first.allSatisfy({
            if case .http = $0 { return true }
            return false
        }) else { throw LauncherError.unsupportedProxy }
        guard first.allSatisfy({ $0 == .http(endpoint) }) else { throw LauncherError.multipleRoutes }
        if config.mode == .manual && config.manualEndpoint != endpoint { throw LauncherError.conflict }
        return endpoint
    }
}

enum SystemProxyResolver {
    static func snapshot() -> ProxySnapshot {
        guard let settings = CFNetworkCopySystemProxySettings()?.takeRetainedValue() else {
            return ProxySnapshot(routes: [:])
        }
        return resolve(settings)
    }

    static func resolve(_ settings: CFDictionary) -> ProxySnapshot {
        let dict = settings as NSDictionary
        let dynamic = ["ProxyAutoConfigEnable", "ProxyAutoDiscoveryEnable"].contains {
            (dict[$0] as? NSNumber)?.boolValue == true
        }
        var result: [Service: [ProxyRoute]] = [:]
        for service in Service.allCases {
            let proxies = CFNetworkCopyProxiesForURL(service.url as CFURL, settings).takeRetainedValue() as NSArray
            let ordered = proxies.map { item -> ProxyRoute in
                guard let value = item as? NSDictionary, let type = value[kCFProxyTypeKey] as? String else { return .unsupported }
                if type == kCFProxyTypeNone as String { return .direct }
                if type == kCFProxyTypeSOCKS as String { return .socks }
                if type == kCFProxyTypeAutoConfigurationURL as String || type == kCFProxyTypeAutoConfigurationJavaScript as String { return .pac }
                if type == kCFProxyTypeHTTP as String || type == kCFProxyTypeHTTPS as String {
                    guard value[kCFProxyUsernameKey] == nil, value[kCFProxyPasswordKey] == nil,
                          let host = value[kCFProxyHostNameKey] as? String,
                          let port = value[kCFProxyPortNumberKey] as? NSNumber,
                          let endpoint = try? ProxyEndpoint(host, port.stringValue) else { return .unsupported }
                    return .http(endpoint)
                }
                return .unsupported
            }
            result[service] = dynamic ? [.pac] + ordered : ordered
        }
        return ProxySnapshot(routes: result)
    }
}
