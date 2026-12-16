# Testing and release / 验收与发布

## v1.0 Beta packaging

维护者在有访达图形会话的 Apple Silicon Mac 上运行 `zsh Scripts/package-beta.sh`。构建使用 Xcode、系统 Python 3.9+、磁盘镜像工具及访达布局自动化。测试者不需要这些开发工具。若已有同名安装包，请先将旧版和校验文件一起归档。

脚本重建应用，在独立临时目录制作镜像，加入 Applications 快捷方式和含 MIT 许可的测试说明。压缩后以只读方式复挂，检查应用、布局文件、图标、背景及本机路径，推出后再校验拷贝。仅通过检查后才向 dist 输出 DMG 和 SHA-256。v1.0 Beta 只做本地临时签名。首次使用新的工具链或机器时仍须实测访达显示和安装体验。

```sh
cd dist
shasum -a 256 -c Gemini-Launcher-v1.0-beta-arm64.dmg.sha256
```

## Local tests

```sh
zsh Scripts/test.sh
zsh Scripts/test.sh --ui
zsh Scripts/build-experiment.sh
.build/experiment B 8080
```

常规测试使用独立偏好域、内存 CFNetwork 配置及模拟网络结果，并检查全量源码类型。附加 UI 测试在本机图形环境中创建未显示的设置窗口，检查控件、回调、忙碌状态和布局，不启动 Gemini。实验工具独立编译，未纳入应用，默认只核对前置条件。示例端口需替换为实际入口。

## Launcher interaction

使用独立的测试账户验证首次打开、关闭再开、仅测试连接后再开、确认保存后冷启动。已有实例也应优先显示首次设置。分别从访达和程序坞按住 Option 打开，验证 4 秒内再次打开、超过 4 秒正常打开、慢速预检设置与取消、交接过程中再次打开、异常后重试。弹出设置应复用同一窗口，取消后的过期结果不得触发启动。

## A–G protocol

仅在独立且已授权的测试环境操作。测试者提前记录可还原网络状态，保留 TUN 关闭证据，准备无认证入口 A、B 及可区分的出口。每次先保存工作并正常退出 Gemini。实验工具只在显式追加 `--launch` 时交接应用，拒绝覆盖已有实例。测试者负责恢复原实验环境。

| 组 | 条件与执行 | 当前状态 |
| --- | --- | --- |
| A | 系统 A，正式候选自动模式，变量和解析参数 | 客户端待测 |
| B | 系统 A，experiment B PORT_A，仅解析参数。确保没有预设全局代理变量 | 待测 |
| C | 系统关闭，experiment C PORT_A，手动 A 与解析参数 | 仅验证正式版限制 |
| D | 系统 A，experiment D PORT_B，反向再测系统 B 与手动 A | 仅验证正式版限制 |
| E | HTTPS 与 SOCKS 分端口，正式候选自动模式 | 模拟 |
| F | 仅 SOCKS5，验证限制提示 | 模拟 |
| G | PAC，验证限制提示与直连例外 | 模拟 |

D 组还要使用正式候选完成 A/A 和 B/B 同入口对照。先核实两个入口分别可用，再按授权、模型加载与切换、流式对话、桌面任务、退出重启、自然续期后请求分别标记时间窗口。分离预检 curl 与 Gemini 主进程、辅助进程连接，交叉比对本地入口、代理连接记录和已知出口映射。禁止读取令牌、解密流量或保存对话。必要时在隔离环境进行单入口不可用对照。同出口只能证明入口，无法归属时记 unknown。

每项实验一行记录，业务阶段分别填写。证据等级见 [兼容性](COMPATIBILITY.md)。

```csv
candidateHash,macOS,gemini,proxyVersion,tunEvidence,group,run,system,manual,stage,entry,egress,evidence,result,limitation
```

结果使用 pass、fail、blocked、notTested、notApplicable 或 unknown。缺失证据不能计为通过。若 C 失败则继续要求系统代理，D 出现系统优先、分流或不确定时继续要求一致。仅在独立复现后按具体版本和功能放宽。

## Release gates

- 基准 A 与拟声明支持的 C、D、E 组合各三次冷启动。核心授权、模型列表及切换、流式对话、重启和至少一次自然令牌续期后的请求均需实证。任务单独验收，未验证时排除声明。
- B 对照记录齐全。C、D 确定边界，E 选对端口或明确限制，F、G 实机安全提示。任何路径不确定时不得承诺强制出口。
- 用最终源码和应用哈希绑定结果。验证 Finder 双击构建、Dock、Option、设置持久化、原型回滚、无源码环境和无开发工具的兼容机器。禁止通过关闭系统安全机制验收。
- 发布前核查 Git 跟踪的文件和发布附件。检查 MIT 署名、图标、品牌、个人信息和实验材料。不要发布个人开发历史、第三方应用包或原始日志。
- v1.0 Beta 支持本地构建与 DMG 测试。当前不提供 CI、Homebrew、公证、纯 SOCKS、完整 PAC、IPv6 入口或多客户端选择。
