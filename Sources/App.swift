import AppKit
import ApplicationServices
import OSLog

@MainActor
final class MenuBarApp: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let chrome = ChromeAccessibility()
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let status = NSMenuItem()
    private let permissionHint = NSMenuItem(title: "若权限已开启，请移除旧条目后重新添加", action: nil, keyEquivalent: "")
    private let toggle = NSMenuItem()
    private let permissionLog = Logger(subsystem: "com.local.CDPAutoAllow", category: "accessibility")
    private var lastTrustState: Bool?
    private var timer: Timer?
    private var approvedCount = 0

    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        menu.delegate = self
        menu.addItem(status)
        menu.addItem(permissionHint)
        menu.addItem(.separator())
        toggle.target = self
        toggle.action = #selector(toggleApproval)
        menu.addItem(toggle)
        let settings = NSMenuItem(title: "打开辅助功能设置", action: #selector(openAccessibilitySettings), keyEquivalent: "")
        settings.target = self
        menu.addItem(settings)
        menu.addItem(.separator())
        menu.addItem(withTitle: "退出 CDP Auto Allow", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        item.menu = menu
        refreshMenu()
    }

    func menuWillOpen(_ menu: NSMenu) {
        refreshMenu()
    }

    @objc private func toggleApproval() {
        if timer != nil {
            pause()
        } else if AXIsProcessTrusted() {
            let timer = Timer(timeInterval: 0.4, target: self, selector: #selector(scan), userInfo: nil, repeats: true)
            self.timer = timer
            RunLoop.main.add(timer, forMode: .default)
            scan()
        } else {
            refreshMenu()
            return
        }
        refreshMenu()
    }

    @objc private func scan() {
        guard AXIsProcessTrusted() else {
            pause()
            refreshMenu()
            return
        }
        approvedCount += chrome.scan()
    }

    @objc private func openAccessibilitySettings() {
        guard let settings = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else {
            return
        }
        NSWorkspace.shared.open(settings)
    }

    private func pause() {
        timer?.invalidate()
        timer = nil
    }

    private func refreshMenu() {
        let trusted = AXIsProcessTrusted()
        if trusted != lastTrustState {
            lastTrustState = trusted
            permissionLog.notice("当前进程的辅助功能授权有效：\(trusted, privacy: .public)")
        }
        if !trusted { pause() }

        let enabled = timer != nil
        item.button?.title = enabled ? "CDP 开" : "CDP 关"
        item.button?.toolTip = "CDP Auto Allow"
        permissionHint.isHidden = trusted
        toggle.isHidden = !trusted
        toggle.title = enabled ? "暂停自动批准" : "开启自动批准"
        if trusted {
            status.title = enabled ? "已批准 \(approvedCount) 次" : "自动批准已暂停"
        } else {
            status.title = "需要 macOS 辅助功能权限"
        }
    }
}

@main
enum CDPAutoAllow {
    @MainActor
    static func main() {
        let app = NSApplication.shared
        let delegate = MenuBarApp()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
}
