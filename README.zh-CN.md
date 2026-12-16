<p align="center"><img src="Docs/Assets/Icon.png" width="120" alt="粉紫色四角星与猫头图标"></p>
<h1 align="center">Gemini Launcher for Mac</h1>
<h3 align="center"><a href="https://github.com/liangzhengzheng/Gemini-Launcher-for-Mac/releases/tag/v1.0-beta">⬇️ 下载 Mac 版 · v1.0 Beta</a></h3>
<p align="center">一款为新手设计的简易 Gemini 启动器。开启系统代理，打开启动器，就能用。</p>
<p align="center">Apple Silicon · macOS 15+ · <a href="LICENSE">MIT</a></p>
<p align="center"><a href="README.md">English</a> · <a href="Docs/COMPATIBILITY.md">兼容性</a> · <a href="Docs/TROUBLESHOOTING.md">故障排查</a> · <a href="Docs/PRIVACY.md">隐私</a></p>

## 新手快速上手

装好官方 Gemini Mac 客户端和 [Gemini Launcher](#安装) 后，只需两步。

1. 在你平时使用的代理软件里打开 **系统代理**，无需开启 TUN。
2. 打开 **Gemini Launcher**。首次使用时保留「自动」，点击「保存并启动」。以后只要系统代理开着，直接点启动器图标即可。

## 为什么用 Gemini Launcher？

- **只为 Gemini 设置代理，无需额外开启 TUN**。启动器会检查 OAuth 身份验证和模型访问相关服务的连通性，再把代理地址和端口传给新启动的 Gemini。无需专门为 Gemini 编写复杂的转发规则，也不会改动系统或其他应用的网络设置。
- **轻量，不在后台常驻**。Gemini 启动后，启动器随即退出，不再占用 CPU 或内存。
- **自动识别端口，即插即用**。换了代理软件或端口，启动器下次启动 Gemini 时会自动读取最新设置，不用自己查端口号。

> **正在研发中**　我们正在开发一款统一启动器，让你在一个地方管理 Antigravity 和其他 AI 客户端的代理路由。当前版本仅支持 Gemini。

<p align="center">
  <img src="Docs/Assets/Setup.png" width="46%" alt="首次设置，自动读取系统代理">
  <img src="Docs/Assets/Manual.png" width="46%" alt="深色模式，手动指定回环地址和端口">
</p>
<p align="center"><sub>界面示例使用模拟端口 8080，实际端口由你的代理客户端决定。</sub></p>

## 准备工作

| 项目 | 要求 |
| --- | --- |
| Mac | Apple Silicon（M 系列），macOS 15 或更高版本。暂不提供 Intel 构建 |
| Gemini | 单独安装 [Google 官方 Gemini for Mac](https://support.google.com/gemini/answer/17011627?hl=zh-Hans)，准备有权使用该服务的账号 |
| 代理 | 已开启系统代理，使用可信、免认证的本机 HTTP CONNECT 或混合端口。支持 IPv4 回环地址，localhost 按 127.0.0.1 处理 |

启动器不提供代理服务。使用时无需管理员权限，也不用安装证书或修改官方 Gemini 客户端。

纯 SOCKS5、PAC、IPv6 代理入口、远程代理和多入口分流暂不支持。无需特定品牌的代理软件。详见[验证范围](Docs/COMPATIBILITY.md)。

> **测试版使用前提**　请先开启 macOS 系统代理。三个检测目标的首选本机代理入口必须一致，手动设置也需与该入口匹配。代理参数对 Gemini 进程生效，启动器无法保证每个请求的实际出口。

## 安装

### 使用 DMG，无需编译

1. 打开 [v1.0 Beta 发布页](https://github.com/liangzhengzheng/Gemini-Launcher-for-Mac/releases/tag/v1.0-beta)，在 **Assets** 下下载 `.dmg` 安装包和对应的 `.dmg.sha256` 校验文件。
2. 在两个文件所在的目录执行校验命令，确认结果为 `OK`。

   ```sh
   shasum -a 256 -c Gemini-Launcher-v1.0-beta-arm64.dmg.sha256
   ```

3. 打开 `Gemini-Launcher-v1.0-beta-arm64.dmg`，把 **Gemini Launcher** 拖到 **Applications**。推出磁盘映像，再从“应用程序”打开启动器。已有旧版时请先备份。

本版使用本地临时签名，未经 Apple 公证。首次打开可能被 macOS 拦截。请核实来源、校验值并阅读 [Apple 安全说明](https://support.apple.com/zh-cn/102445)。校验不一致或系统提示文件损坏、恶意软件时请停止安装。

### 从源码构建

安装含 Swift 6 和配套 macOS SDK 的 Xcode。在仓库根目录双击 `Build.command`，或运行：

```sh
zsh build.sh
```

构建完成后访达会定位 `dist/Gemini Launcher.app`。将其复制到“应用程序”即可脱离源码运行。运行时使用系统框架和 macOS 自带的 curl，无需安装第三方 Swift 包。构建与打包测试详见[开发者指南](Docs/TESTING.md)。

## 日常使用

1. **首次打开**　保留“自动”，检查系统代理地址。点击“测试连接”只执行匿名检查。确认后点“保存并启动”。取消或只测试时，下次仍显示首次设置。
2. **再次打开**　使用启动器图标。连接正常时自动启动，预检较慢时显示进度。直接从原版 Gemini 图标或登录项启动会跳过启动器。
3. **修改配置**　按住 ⌥ Option 打开启动器，或在 4 秒内打开两次。手动模式可以测试其他端口，但只有与系统入口一致时才能保存。点“恢复自动”后再保存即可取消手动配置。
4. **Gemini 已运行**　普通打开只激活已有实例。设置窗口允许保存配置。先保存工作，再在 Gemini 中按 ⌘Q 完全退出，随后重新打开启动器让设置生效。

## 检查与反馈

以下命令适用于已复制到“应用程序”的版本。前两项不会启动 Gemini。

```sh
bin="/Applications/Gemini Launcher.app/Contents/MacOS/GeminiLauncher"
"$bin" --inspect
"$bin" --check
"$bin" --settings
```

| 入口 | 用途 |
| --- | --- |
| `--inspect` | 核验 Gemini 身份，列出候选目标和代理选择，不发起服务探测 |
| `--check` | 追加本机端口、CONNECT、TLS 和匿名 HTTPS 响应检查。退出码 0 表示核心目标通过，任务候选结果另看 |
| `--settings` | 直接打开设置窗口 |

“连接正常”只说明匿名请求获得了预期响应。账号授权、模型切换、流式对话和桌面任务需要在官方客户端中确认。内部启动参数 `-app_enableProxyResolver` 可能随 Gemini 更新失效。子进程可能继承代理变量，也可能使用不同网络路径。

如需反馈，请先看[故障排查](Docs/TROUBLESHOOTING.md)，再提供版本、代理类型、失败步骤和脱敏错误提示。请勿上传账号、令牌、聊天内容、订阅链接、出口 IP、完整日志或未遮挡的截图。见[隐私说明](Docs/PRIVACY.md)。

## 撤销与卸载

保存工作，完全退出 Gemini，然后直接打开官方应用。移除启动器及其程序坞图标即可。若还要移除启动器自己的设置，请先退出启动器，再执行：

```sh
defaults delete org.geminilauncher.mac
```

## 许可与声明

本项目按 [MIT 许可证](LICENSE) 分发。项目独立开发，与 Google、Clash 及相关客户端项目无隶属或背书关系。图标由本仓库中的 [Swift 绘图代码](Sources/Icon.swift) 生成。第三方商标归各自权利人所有，仓库不包含官方 Gemini、代理客户端或订阅。
