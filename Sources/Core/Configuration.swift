import Foundation
import Darwin

enum LauncherError: String, Error, Sendable {
    case invalidHost, invalidPort, invalidConfiguration, newerConfiguration
    case noSystemProxy, directException, unsupportedProxy, pac, multipleRoutes, conflict
    case geminiNotFound, invalidGeminiBundle, launchFailed, systemChanged, saveFailed

    var message: String {
        switch self {
        case .invalidHost: "请输入本机 IPv4 回环地址或 localhost，不含协议、路径或凭据。"
        case .invalidPort: "请输入 1 到 65535 之间的端口号。"
        case .invalidConfiguration: "设置已损坏。请重新确认设置后保存。"
        case .newerConfiguration: "设置来自更新版本。请使用新版启动器，当前版本不会覆盖设置。"
        case .noSystemProxy: "未检测到可用系统代理。当前版本需要开启本机 HTTP 或混合代理。"
        case .directException: "部分目标要求直连。请检查系统代理例外，启动器不会覆盖它们。"
        case .unsupportedProxy: "请使用无需认证的本机 HTTP CONNECT 或混合端口。暂不支持纯 SOCKS 或远程入口。"
        case .pac: "检测到 PAC 或自动发现。暂不支持动态代理，请检查系统代理设置。"
        case .multipleRoutes: "目标使用不同入口，无法安全合并。请检查系统代理。"
        case .conflict: "手动端口与系统代理不同，Gemini 可能仍走系统代理。请恢复自动或使用一致的入口。"
        case .geminiNotFound: "未找到 Gemini。请先将官方应用安装到“应用程序”文件夹。"
        case .invalidGeminiBundle: "无法确认 Gemini 的身份或签名。请检查官方安装。"
        case .launchFailed: "启动失败。请检查 Gemini 安装和系统安全提示，再试一次。"
        case .systemChanged: "检查期间系统代理已变化，请重新测试。"
        case .saveFailed: "未能保存设置，请重试。"
        }
    }
}

struct ProxyEndpoint: Codable, Equatable, Sendable {
    let host: String
    let port: UInt16
    var address: String { "\(host):\(port)" }
    var proxy: String { "http://" + address }

    init(_ input: String, _ number: String) throws {
        let name = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let ip = name == "localhost" ? "127.0.0.1" : name
        var value = in_addr()
        guard ip.hasPrefix("127."), !ip.utf8.contains(0), inet_pton(AF_INET, ip, &value) == 1 else {
            throw LauncherError.invalidHost
        }
        guard number.utf8.allSatisfy({ (48...57).contains($0) }), let port = UInt16(number), port > 0 else {
            throw LauncherError.invalidPort
        }
        self.host = ip
        self.port = port
    }
    init(from decoder: Decoder) throws {
        let fields = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(fields.decode(String.self, forKey: .host),
                      String(fields.decode(UInt16.self, forKey: .port)))
    }
}

struct LauncherConfiguration: Codable, Equatable, Sendable {
    enum Mode: String, Codable { case automatic, manual }
    var schemaVersion = 1
    var mode: Mode = .automatic
    var manualEndpoint: ProxyEndpoint?
    static let automatic = LauncherConfiguration()
    static func manual(_ endpoint: ProxyEndpoint) -> Self {
        .init(mode: .manual, manualEndpoint: endpoint)
    }
}

struct ConfigurationStore {
    let defaults: UserDefaults
    init(_ defaults: UserDefaults = .standard) { self.defaults = defaults }
    // An explicit save is the only action that completes initial setup.
    var needsSetup: Bool { defaults.object(forKey: "configuration") == nil }

    func takeQuickReopen(at now: Date = Date()) -> Bool {
        guard let previous = defaults.object(forKey: "lastNormalOpen") as? Date else { return false }
        defaults.removeObject(forKey: "lastNormalOpen")
        let elapsed = now.timeIntervalSince(previous)
        return elapsed >= 0 && elapsed <= 4
    }
    func armQuickReopen(at now: Date = Date()) {
        defaults.set(now, forKey: "lastNormalOpen")
    }

    func load() throws -> LauncherConfiguration {
        guard defaults.object(forKey: "configuration") != nil else { return .automatic }
        guard let data = defaults.data(forKey: "configuration"),
              let fields = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let version = fields["schemaVersion"] as? Int else { throw LauncherError.invalidConfiguration }
        if version > 1 { throw LauncherError.newerConfiguration }
        guard version == 1, let config = try? JSONDecoder().decode(LauncherConfiguration.self, from: data),
              (config.mode == .manual) == (config.manualEndpoint != nil) else { throw LauncherError.invalidConfiguration }
        return config
    }
    func save(_ configuration: LauncherConfiguration) throws {
        do { _ = try load() } catch LauncherError.invalidConfiguration { /* Explicit repair */ }
        let data = try JSONEncoder().encode(configuration)
        defaults.set(data, forKey: "configuration")
        guard defaults.data(forKey: "configuration") == data else { throw LauncherError.saveFailed }
    }
    var previous: ProxyEndpoint? {
        defaults.data(forKey: "lastSuccessfulEndpoint").flatMap { try? JSONDecoder().decode(ProxyEndpoint.self, from: $0) }
    }
    func record(_ key: String, endpoint: ProxyEndpoint) {
        defaults.set(try? JSONEncoder().encode(endpoint), forKey: "lastSuccessfulEndpoint")
        defaults.set(key, forKey: "lastLaunch")
    }
}
