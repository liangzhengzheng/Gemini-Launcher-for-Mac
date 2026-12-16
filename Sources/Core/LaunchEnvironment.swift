import Foundation

enum LaunchEnvironment {
    static let arguments: [String] = {
        let value = #"{"defaultValue":{"_0":true}}"#
        return ["-app_enableProxyResolver", "<" + value.utf8.map { String(format: "%02x", $0) }.joined() + ">"]
    }()
    static func variables(_ endpoint: ProxyEndpoint) -> [String: String] {
        let proxy = endpoint.proxy
        let bypass = "localhost,127.0.0.1,::1"
        return ["HTTP_PROXY": proxy, "HTTPS_PROXY": proxy, "http_proxy": proxy, "https_proxy": proxy,
                "grpc_proxy": proxy, "NO_PROXY": bypass, "no_proxy": bypass, "no_grpc_proxy": bypass]
    }
}
