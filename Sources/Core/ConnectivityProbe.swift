import Foundation
import Darwin

enum ProbeResult: String, Sendable {
    case reachable, unavailable, authenticationRequired, tunnelFailed, tlsFailed
    case timeout, unexpectedResponse, rateLimited, cancelled, probeUnavailable
    var message: String {
        switch self {
        case .reachable: "隧道、TLS 及服务响应正常"
        case .unavailable: "端口未连接，请检查本地代理"
        case .authenticationRequired: "代理要求认证，请更换入口"
        case .tunnelFailed: "CONNECT 隧道失败，请检查代理规则或节点"
        case .tlsFailed: "TLS 验证失败，请检查网络与证书"
        case .timeout: "验证超时，请检查网络并重试"
        case .unexpectedResponse: "服务响应异常，请检查节点或稍后重试"
        case .rateLimited: "服务正在限流，请稍后重试"
        case .cancelled: "测试已取消"
        case .probeUnavailable: "无法运行系统连接检查"
        }
    }
}

struct ProbeReport: Sendable {
    let listening: Bool
    var results: [Service: ProbeResult] = [:]
    var ready: Bool { listening && results[.authentication] == .reachable && results[.models] == .reachable }
    var summary: String {
        guard listening else { return ProbeResult.unavailable.message }
        return (["TCP 已连接"] + Service.allCases.compactMap { service in
            results[service].map { "\(service.label) · \($0.message)" }
        }).joined(separator: "\n")
    }
}

enum ConnectivityProbe {
    static func classify(exit: Int32, tunnel: Int, status: Int, html: Bool = false) -> ProbeResult {
        if tunnel == 407 { return .authenticationRequired }
        if exit == 28 { return .timeout }
        if exit == 7 { return .unavailable }
        guard tunnel == 200 else { return .tunnelFailed }
        if [35,51,58,59,60,77,83,90,91].contains(exit) { return .tlsFailed }
        if status == 429 { return .rateLimited }
        // Anonymous HEAD on an RPC host root can return a missing method or route.
        guard exit == 0, !(html && status == 200), [200,204,401,404,405].contains(status) else { return .unexpectedResponse }
        return .reachable
    }

    // Fixed executable, no shell, no user curl configuration, credentials, redirects or proxy bypass.
    static func probe(_ endpoint: ProxyEndpoint, _ service: Service, full: Bool) async -> ProbeResult {
        guard !Task.isCancelled else { return .cancelled }
        let process = Process()
        let output = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/curl")
        process.environment = ["LC_ALL": "C"]
        process.arguments = ["-q", "--silent", "--head", "--output", "/dev/null",
                             "--proxy", endpoint.proxy, "--noproxy", "", "--proto", "=https",
                             "--connect-timeout", "3", "--max-time", full ? "10" : "5",
                             "--write-out", "%{http_connect} %{response_code} %{content_type}", service.url.absoluteString]
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { return .probeUnavailable }
        while process.isRunning {
            do { try await Task.sleep(for: .milliseconds(40)) }
            catch {
                if process.isRunning { process.terminate() }
                return .cancelled
            }
        }
        let data = output.fileHandleForReading.readDataToEndOfFile()
        let values = String(decoding: data, as: UTF8.self).split(separator: " ").prefix(2).compactMap { Int($0) }
        guard values.count == 2 else { return .probeUnavailable }
        return classify(exit: process.terminationStatus, tunnel: values[0], status: values[1],
                        html: String(decoding: data, as: UTF8.self).lowercased().contains("text/html"))
    }

    static func run(_ endpoint: ProxyEndpoint, full: Bool) async -> ProbeReport {
        guard !Task.isCancelled, listening(endpoint) else { return ProbeReport(listening: false) }
        return await withTaskGroup(of: (Service, ProbeResult).self) { group in
            var report = ProbeReport(listening: true)
            for service in Service.allCases where full || service != .tasks {
                group.addTask { (service, await probe(endpoint, service, full: full)) }
            }
            for await (service, result) in group { report.results[service] = result }
            return report
        }
    }

    static func listening(_ endpoint: ProxyEndpoint) -> Bool {
        let socketFD = Darwin.socket(AF_INET, SOCK_STREAM, 0)
        guard socketFD >= 0 else { return false }
        defer { Darwin.close(socketFD) }
        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_addr.s_addr = inet_addr(endpoint.host)
        address.sin_port = endpoint.port.bigEndian
        guard fcntl(socketFD, F_SETFL, O_NONBLOCK) != -1 else { return false }
        let status = withUnsafePointer(to: &address) {
            $0.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                Darwin.connect(socketFD, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
            }
        }
        if status == 0 { return true }
        guard errno == EINPROGRESS else { return false }
        var event = pollfd(fd: socketFD, events: Int16(POLLOUT), revents: 0)
        guard poll(&event, 1, 1500) == 1 else { return false }
        var error: Int32 = 0
        var length = socklen_t(MemoryLayout<Int32>.size)
        return getsockopt(socketFD, SOL_SOCKET, SO_ERROR, &error, &length) == 0 && error == 0
    }
}
