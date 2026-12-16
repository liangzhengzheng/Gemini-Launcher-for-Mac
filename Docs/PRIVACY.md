# Privacy / 隐私

The launcher reads local system proxy decisions and Gemini installation and process metadata. It sends anonymous HTTPS HEAD probes through the selected HTTP CONNECT proxy using the system curl, with a fixed executable, no user curl configuration, no redirects, cookies or credentials. Network operators may see destination and connection metadata. No analytics or background service.

- 本版只保存独立偏好域 `org.geminilauncher.mac` 中的配置版本、模式、手动入口、上次完成启动交接的入口和进程标识、启动时间及配置摘要。为识别 4 秒内再次打开的操作，另存一次普通启动或激活的时间，下次打开时取出并清除。上次入口只供核对。
- 普通冷启动对登录和模型候选主机执行匿名检查。完整测试增加任务候选主机。所有候选均参与系统路由一致性检查。测试手动入口会向该入口发起连接，即使它与系统设置不同。
- 不读取聊天记录、代理订阅、账号令牌、用户 Cookie 或业务响应正文。不拦截 TLS，不安装证书，不更改代理、路由、DNS 或登录项。
- 仅对新启动的 Gemini 传入临时参数和代理变量。辅助进程可能继承变量，也可能使用其他路径。请仅使用可信的本地代理。
- 开发实验只在隔离环境中保留必要元数据。公开记录请用 A、B 代替出口和地址，移除账号、路径、设备名、节点、时间关联标识与正文。不要公开原始日志、私有备份或个人开发历史。
- 删除本版偏好见 [撤销说明](../README.zh-CN.md)。
