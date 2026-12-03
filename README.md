# Chrome CDP Auto Allow

macOS 菜单栏工具，为 `chrome-devtools-mcp --autoConnect` 自动点击 Google Chrome 原生「允许远程调试」确认框。使用你已经打开的 Chrome 实例。支持英文和简体中文的 Chrome 界面。

## 安装和使用

1. 确认已安装 Xcode Command Line Tools，然后在仓库目录运行 `./scripts/install.sh`。安装器会编译并签名本地 App，安装到 `~/Applications/CDP Auto Allow.app`，并将它设为登录时启动。
2. 打开「系统设置 → 隐私与安全性 → 辅助功能」。macOS 27.2 中该页面叫「设备控制和数据访问」。点「+」，按 `Cmd+Shift+G`，输入 `~/Applications/CDP Auto Allow.app`，添加后打开开关。也可以运行 `./scripts/grant-permission.sh` 跳转到设置。
3. 点菜单栏的「CDP 关」，选择「开启自动批准」。App 每次启动时默认暂停。调试完成后可在菜单中暂停或退出。
4. 在 Chrome 的 `chrome://inspect/#remote-debugging` 启用远程调试。使用已经配置 `--autoConnect` 的 Agent 调用 Chrome DevTools MCP 的 `list_pages`。菜单会显示本次运行已批准的次数。

Chrome 弹窗没有提供可核验的连接方身份。开启期间，只要 Chrome 显示这个调试确认框，App 就会批准点击所对应的连接请求。只在信任当前使用环境时开启，因为调试客户端可以访问正在使用的 Chrome 会话。

## 匹配范围

App 通过 macOS 辅助功能 API 检查 Google Chrome 的原生模态窗口与附属弹窗。弹窗稳定显示后，只有标题、正文和同一弹窗内唯一可用的「允许」按钮都匹配时，才按下该按钮。同一个弹窗只尝试一次，后续弹窗独立处理。窗口大小、网页文本和键盘焦点不参与判断。

## 检查和卸载

- `./scripts/doctor.sh` 检查 App 签名和 LaunchAgent 状态。权限和开启状态可在菜单中确认。
- 用 `log show --last 10m --predicate 'subsystem == "com.local.CDPAutoAllow"'` 查看批准成功和辅助功能错误码。日志不包含窗口标题或弹窗正文。
- 需要重装时运行 `./scripts/install.sh`。只有 App 源码、编译参数、Info.plist 或内置图标改变，或现有签名无效时才重建。重建会改变本地签名，系统可能继续显示旧条目的开关已打开。若菜单提示需要权限，在权限列表中选中旧条目并点击「−」，再用「+」添加已安装的 App 并开启权限。菜单若仍显示旧状态，退出 App 后用 Finder 重新打开。
- 运行 `./scripts/uninstall.sh` 停止登录启动项，并把 App 和启动配置移入系统回收站。辅助功能授权可在系统设置中撤销。

## 开发验证

运行 `./scripts/test.sh` 检查真实弹窗的匹配规则，以及其他弹窗、缺失按钮和名称歧义等拒绝路径。该命令不需要辅助功能授权。

## License

MIT
