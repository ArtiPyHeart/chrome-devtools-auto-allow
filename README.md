# CDP Auto Allow

macOS 菜单栏工具。开启后，它会自动点击 Google Chrome 的「允许远程调试」确认框，供使用 `chrome-devtools-mcp --autoConnect` 的 Agent 连接已打开的 Chrome。支持 Chrome 的英文和简体中文界面。

## 新 Mac 安装

准备 Google Chrome 稳定版（144 或更新）和 Xcode 或 Xcode Command Line Tools。Agent 使用本机的 Chrome DevTools MCP 连接 Chrome；若通过 `npx` 运行 MCP，需要 Node.js LTS 和 npm。App 使用 macOS 自带的框架，在每台 Mac 上本地编译。 [Apple 构建工具说明](https://developer.apple.com/documentation/xcode/installing-the-command-line-tools) · [Chrome DevTools MCP 依赖](https://github.com/ChromeDevTools/chrome-devtools-mcp#requirements)

如果还没有 Xcode 或 Command Line Tools，在终端运行 `xcode-select --install`，等系统安装完成后再继续。

### 1. 克隆并安装 App

在已登录 macOS 桌面的用户终端运行：

```bash
git clone https://github.com/ArtiPyHeart/chrome-devtools-auto-allow.git
cd chrome-devtools-auto-allow
./scripts/install.sh
```

安装器会使用当前用户的目录，生成并签名 `~/Applications/CDP Auto Allow.app`，随 App 一起打包图标，并注册登录启动项。每次启动默认暂停，菜单栏显示「CDP 关」。

### 2. 授予 macOS 权限

运行 `./scripts/grant-permission.sh`，或从「CDP 关」菜单选择「打开辅助功能设置」。也可以手动进入「系统设置 → 隐私与安全性 → 辅助功能」。macOS 27.2 中该页面叫「设备控制和数据访问」。

点击「+」，按 `Cmd+Shift+G`，输入 `~/Applications/CDP Auto Allow.app`，添加后打开开关。再点一次「CDP 关」，确认菜单出现「开启自动批准」。

### 3. 开启 Chrome 远程调试

打开 Google Chrome，访问 `chrome://inspect/#remote-debugging`，开启「允许对这个浏览器实例进行远程调试」。保留 Chrome 和至少一个窗口。 [Chrome 官方连接说明](https://developer.chrome.com/docs/devtools/agents/get-started/configuration/#automatic-connection-chrome-144)

确认现有 Agent 的 Chrome DevTools MCP 使用 `--autoConnect` 连接本机正在运行的 Chrome。若已配置这个参数，可以直接开始验证。

### 4. 验证

从菜单栏「CDP 关」选择「开启自动批准」，在一个尚未连接 Chrome 的 Agent 会话里调用 Chrome DevTools MCP 的 `list_pages`。Chrome 的确认框会短暂出现后关闭，Agent 会返回已打开的标签页，菜单里的批准次数会增加。调试完成可从「CDP 开」菜单暂停。

## 排障

- **菜单栏没有 App。** 先运行 `./scripts/doctor.sh` 检查签名、登录启动项和 App 进程。若已退出 App，通过 Finder 打开 `~/Applications/CDP Auto Allow.app`。
- **系统开关已打开，菜单仍提示需要权限。** 更新后的 App 可能有新的签名。选中权限列表里的旧条目并点「−」，再用「+」添加当前 App，打开开关。菜单若仍显示旧状态，退出 App 后从 Finder 重新打开。
- **Agent 调用时看不到 Chrome 确认框。** 核对 Chrome 已运行、远程调试开关已开启，以及 Agent 的 MCP 参数包含 `--autoConnect`。如果提示 `Could not find DevToolsActivePort` 或 `EPERM`，核对 macOS「文件与文件夹」里运行 MCP 的终端或客户端是否允许访问 Google Chrome。这项权限和授予 CDP Auto Allow 的辅助功能权限各自独立。 [Chrome DevTools MCP 排障文档](https://github.com/ChromeDevTools/chrome-devtools-mcp/blob/main/docs/troubleshooting.md)
- **确认框出现却没有自动通过。** 确认菜单显示「CDP 开」，且使用的是 Google Chrome 稳定版的英文或简体中文界面。可用下面的命令查看 App 的权限状态、点击结果或辅助功能错误码。

```bash
log show --last 10m --predicate 'subsystem == "com.local.CDPAutoAllow"'
```

## 更新和卸载

- 更新 fork 的检出目录后重新运行 `./scripts/install.sh`。构建输入相同且现有签名有效时，安装器复用已安装的 App 和签名。代码、编译参数或图标等构建输入变化时会生成新签名，可按上面的步骤重新授权。
- 运行 `./scripts/uninstall.sh` 停止 App、卸载登录启动项，并把 App 和启动配置移到系统回收站。可在系统设置中移除 App 的授权条目。

## 实现和开发

App 只检查 Google Chrome 的原生模态窗口。它核对弹窗标题、正文和唯一可用的「允许」按钮，等弹窗稳定后再对该按钮执行一次 `AXPress`。开启期间，能触发这类确认框的调试请求均可被批准。Chrome 没有提供可核验的请求方身份，调试客户端获准后能访问当前浏览器会话，因此请在使用受信任的 Agent 时开启。 [Chromium 弹窗实现](https://chromium.googlesource.com/chromium/src/+/HEAD/chrome/browser/devtools/devtools_connection_dialog.cc) · [Chrome 会话权限说明](https://developer.chrome.com/docs/devtools/agents/get-started/configuration/#connect-to-an-existing-browser-session)

- [Sources](Sources/) 存放 Swift 源码、App 配置和 [内置图标](Sources/AppIcon.icns)。
- [scripts](scripts/) 存放安装、权限引导、诊断、卸载和测试脚本。
- [launchd](launchd/) 存放登录启动项模板。

运行 `./scripts/test.sh` 验证弹窗匹配、从零构建与签名、图标打包和 LaunchAgent 配置。测试使用临时目录。

## 许可

[MIT](LICENSE)
