<p align="center"><img src="Docs/Assets/Icon.png" width="120" alt="A white four-point star and cat outline on a pink and lavender tile"></p>
<h1 align="center">Gemini Launcher for Mac</h1>
<p align="center">Launch the official Gemini Mac app through an existing local proxy.</p>
<p align="center"><strong>v1.0 Beta</strong> · Apple Silicon · macOS 15+ · <a href="LICENSE">MIT</a></p>
<p align="center"><a href="README.zh-CN.md"><strong>简体中文</strong></a> · <a href="Docs/COMPATIBILITY.md">Compatibility</a> · <a href="Docs/TROUBLESHOOTING.md">Troubleshooting</a> · <a href="Docs/PRIVACY.md">Privacy</a></p>

If your browser reaches Google through a proxy but the Gemini desktop app times out during sign-in or loading, this small launcher may help. It checks the routes macOS selects for representative Google services, tests the local proxy, and passes temporary settings to a new Gemini process. It exits after handoff.

- **No background service.** No admin access, certificate installation, TUN requirement or edits to the official app.
- **Automatic discovery.** Change proxy clients or ports without recompiling. The next cold launch reads the current system settings.
- **Session preservation.** Opening the launcher while Gemini is running activates the existing instance. It never force-quits Gemini.

> **Beta limitation** — Enable the macOS system proxy first. Manual mode currently requires the same first-choice endpoint for all three candidate hosts. The launcher does not provide a proxy or guarantee the route of every Gemini request.

<p align="center">
  <img src="Docs/Assets/Setup.png" width="46%" alt="Initial setup with automatic system proxy discovery">
  <img src="Docs/Assets/Manual.png" width="46%" alt="Manual address and port entry in dark mode">
</p>
<p align="center"><sub>The settings interface is in Simplified Chinese. Port 8080 is sample data.</sub></p>

## Requirements

| Component | What you need |
| --- | --- |
| Mac | Apple Silicon and macOS 15 or later. No Intel build |
| Gemini | Install [Google’s official Gemini for Mac](https://support.google.com/gemini/answer/17011627?hl=en) separately and use an eligible account |
| Proxy | Enable the system proxy with a trusted, unauthenticated local HTTP CONNECT or mixed port. Use IPv4 loopback or localhost, which resolves to 127.0.0.1 here |

SOCKS-only, PAC, IPv6 listeners, remote proxies and split routing across different endpoints are outside this beta. See the [compatibility notes](Docs/COMPATIBILITY.md).

## Install

### From a DMG

1. Look for the `v1.0-beta` pre-release under **Releases**. Download the DMG and its matching checksum file. If binaries are unavailable, build from source below.
2. In the download directory, verify the checksum and confirm the result is `OK`.

   ```sh
   shasum -a 256 -c Gemini-Launcher-v1.0-beta-arm64.dmg.sha256
   ```

3. Open `Gemini-Launcher-v1.0-beta-arm64.dmg`, drag **Gemini Launcher** into **Applications**, eject the disk image and open the installed copy. Back up any previous copy first.

This beta is ad-hoc signed and has not been notarized by Apple. macOS may block the first launch. Verify the origin and checksum and consult [Apple’s safety guidance](https://support.apple.com/en-us/102445). Stop if verification fails or macOS reports damage or malware.

### From source

Install Xcode with Swift 6 and a matching macOS SDK. Double-click `Build.command` or run this command from the repository root.

```sh
zsh build.sh
```

Finder reveals `dist/Gemini Launcher.app`. Copy it into Applications. It runs independently of the source tree using macOS frameworks and the system curl. No third-party Swift packages are required. See [tests and packaging](Docs/TESTING.md).

## Use the launcher

| When | What to do |
| --- | --- |
| First launch | Keep **自动** (Automatic), check the endpoint and optionally click **测试连接** (Test). Click **保存并启动** (Save and Launch). Testing or cancelling alone leaves setup pending. |
| Daily use | Open the launcher from Finder or the Dock. A slow check shows progress. The original Gemini icon and login items can bypass the launcher. |
| Change settings | Hold Option while opening the launcher, or open it twice within four seconds. **手动** (Manual) allows testing a different endpoint. Saving requires agreement with the system route. **恢复自动** returns the draft to automatic mode. |
| Gemini is running | **保存设置** saves without restarting Gemini. Save your work, quit Gemini with ⌘Q, and use the launcher again to apply the new settings. |

## Diagnostics

```sh
bin="/Applications/Gemini Launcher.app/Contents/MacOS/GeminiLauncher"
"$bin" --inspect
"$bin" --check
"$bin" --settings
```

- `--inspect` checks Gemini’s app identity and prints the proxy decisions without service probes.
- `--check` also tests TCP, CONNECT, TLS and anonymous HTTPS responses. Exit 0 covers the core targets. Check the optional task result separately.
- `--settings` opens the settings window directly.

Neither diagnostic command starts Gemini. Anonymous responses cannot verify sign-in, model switching, streaming or desktop tasks. The internal `-app_enableProxyResolver` argument may change with client updates. Child processes may inherit proxy variables or follow different routes.

For issues, include versions, proxy type, steps to reproduce and redacted errors. Omit account details, tokens, conversation content, proxy subscriptions, exit IPs, full logs and unredacted screenshots. See [privacy](Docs/PRIVACY.md) and [troubleshooting](Docs/TROUBLESHOOTING.md).

## Undo or uninstall

Save your work, fully quit Gemini and open the original app directly. Remove the launcher and its Dock shortcut. To also delete the launcher's local preferences, quit the launcher and run:

```sh
defaults delete org.geminilauncher.mac
```

## License and attribution

[MIT](LICENSE). This independent project is not affiliated with or endorsed by Google, Clash or their associated client projects. The icon is drawn by the project's [Swift code](Sources/Icon.swift). Third-party trademarks belong to their respective owners. The repository includes no Google app, proxy client or subscription.
