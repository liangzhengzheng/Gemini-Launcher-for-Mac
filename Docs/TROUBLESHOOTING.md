# Troubleshooting / 故障排查

| 现象 | 处理 |
| --- | --- |
| 构建工具缺失或模块不兼容 | 安装带 Swift 6 和匹配 SDK 的完整 Xcode，完成首次启动。可对本次构建设置下方环境变量，无需全局切换 |
| 图标打包失败 | 确认系统图像服务可用，使用本机终端构建。受限沙箱可能使 iconutil 返回 Invalid Iconset |
| 提示另一个构建正在运行 | 先等待完成。异常中断时确认已无构建，检查 dist 下隐藏的暂存目录和 previous.app，再移除遗留空锁目录 |
| Gemini 身份校验失败 | 检查官方应用、签名及安装路径。不要绕过系统安全检查 |
| 自动识别失败 | 确认 HTTP CONNECT 或混合端口已用于 HTTPS，检查代理例外、PAC 及各目标首选结果 |
| 手动测试成功但无法保存 | 检查与系统入口是否一致。当前测试版不保证手动端口能覆盖内部解析器 |
| TCP 失败 | 检查客户端运行状态、监听地址和端口 |
| CONNECT 失败或 407 | 检查节点、规则、端口协议和认证要求 |
| TLS 失败 | 检查系统时间和可信网络，不关闭证书校验 |
| 服务异常或超时 | 重试并分别检查匿名响应、代理链和服务状态。HTML 成功页、重定向和限流不会标为连接正常 |
| Gemini 授权或模型失败 | 确认真正退出后通过启动器重开，核对 Gemini 版本和账号服务资格。不要上传原始日志 |
| 误用旧版 | 检查应用所在路径及程序坞指向。测试版标识为 org.geminilauncher.mac |

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer zsh build.sh
codesign --verify --strict --verbose=2 "dist/Gemini Launcher.app"
```

### Rollback / 回滚

构建仅更新 dist 中同标识的应用。上一份应用保留为 dist 下隐藏的 .previous-*.app。用访达显示隐藏文件并复制回独立目录，先校验签名。回退到官方应用时，保存工作、完全退出 Gemini 并直接打开原版。不要清除 Gemini 的账号状态。
