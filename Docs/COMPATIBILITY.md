# Compatibility / 兼容性

**v1.0 Beta · build 6 · arm64**

This beta targets macOS 15+ on Apple Silicon. Keep the system proxy enabled. Manual mode must match the first local HTTP CONNECT endpoint selected for each candidate host. Full Gemini workflows, independent routing and cross-device installation remain unverified.

## 测试覆盖

| 项目 | 证据与边界 |
| --- | --- |
| 构建和打包 | 本地 arm64 构建、临时签名、DMG 复挂及拷贝校验通过。最低部署目标为 macOS 15.0，最低版本实机、跨设备安装和下载后首次打开待测 |
| 代理选择与界面 | 离线断言及设置窗口测试通过，覆盖模拟配置、回调和布局。示意图使用固定示例数据 |
| 系统代理开启 | 自动模式面向无需认证的本机 HTTP CONNECT 或混合端口。手动模式仅接受与系统首选一致的入口 |
| 系统代理关闭或端口冲突 | 允许单独测试手动入口。正式启动流程会阻止使用不一致的入口，未确认可绕过系统选择 |
| 代理客户端与实际业务 | 未对本版声明任何具体客户端组合通过完整实测。登录、模型切换、流式对话、任务、重启、令牌续期和实际出口均待验证 |

## 探测范围

启动器按 URL 检查三个候选主机。登录使用 `oauth2.googleapis.com`，模型和任务分别使用 `robinfrontend-pa.googleapis.com` 和 `webchannel-robinfrontend-pa.googleapis.com`。检查只访问 HTTPS 根路径。响应可以帮助判断连通性，无法确认账号授权或业务 API 成功。实际业务可能使用其他域名、路径或辅助进程。

## 记录规则

[实验记录](TESTING.md)使用 S 表示模拟配置，N 表示匿名网络检查，E 表示客户端业务实测，P 表示路径归属证据。预检进程和 Gemini 的连接须分别记录。只确认本地端口时不得宣称已确认出口。缺少实测证据时保留上述限制。
