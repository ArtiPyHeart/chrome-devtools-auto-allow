import AppKit
import ApplicationServices
import OSLog

@MainActor
final class ChromeAccessibility {
    private let log = Logger(subsystem: "com.local.CDPAutoAllow", category: "approval")
    private var observations: [Observation] = []

    private struct Observation {
        let dialog: AXUIElement
        let firstSeen: TimeInterval
        var pressed = false
    }

    func scan() -> Int {
        guard AXIsProcessTrusted() else { return 0 }
        guard let dialogs = visibleDialogs() else { return 0 }
        let now = ProcessInfo.processInfo.systemUptime
        let settleTime = NSEvent.doubleClickInterval + 0.35

        // 窗口一旦关闭便忘记它。连续弹出的新窗口不受上一请求影响。
        observations.removeAll { observation in
            !dialogs.contains { CFEqual(observation.dialog, $0) }
        }

        var approved = 0
        for dialog in dialogs {
            guard let index = observations.firstIndex(where: { CFEqual($0.dialog, dialog) }) else {
                observations.append(Observation(dialog: dialog, firstSeen: now))
                continue
            }
            // Chrome 可能忽略刚出现的弹窗上的操作，即使 AXPress 返回成功。
            // 等同一个弹窗稳定显示后重新核对标题、正文与按钮。
            guard !observations[index].pressed, now - observations[index].firstSeen >= settleTime else {
                continue
            }
            guard let button = Self.allowButton(in: dialog) else { continue }
            observations[index].pressed = true

            let result = AXUIElementPerformAction(button, kAXPressAction as CFString)
            if result == .success {
                approved += 1
                log.notice("Chrome 调试确认已批准")
            } else {
                log.error("点击 Chrome 调试确认失败，AX 错误码 \(result.rawValue, privacy: .public)")
            }
        }
        return approved
    }

    func visibleDialogs() -> [AXUIElement]? {
        var dialogs: [AXUIElement] = []
        for chrome in NSRunningApplication.runningApplications(withBundleIdentifier: "com.google.Chrome") {
            let application = AXUIElementCreateApplication(chrome.processIdentifier)
            AXUIElementSetMessagingTimeout(application, 0.25)
            guard let windows: [AXUIElement] = Self.attribute(application, kAXWindowsAttribute) else { return nil }
            for window in windows {
                if Self.isDialog(window) { Self.add(window, to: &dialogs) }

                // 只查看窗口直属的原生弹窗。网页树位于更深层的 AXWebArea 内。
                let children: [AXUIElement] = Self.attribute(window, kAXChildrenAttribute) ?? []
                for child in children where Self.isDialog(child) { Self.add(child, to: &dialogs) }
            }
        }
        return dialogs
    }

    private static func allowButton(in dialog: AXUIElement) -> AXUIElement? {
        guard let title: String = attribute(dialog, kAXTitleAttribute),
            RemoteDebuggingPrompt.recognizesTitle(title)
        else { return nil }

        var paragraphs: [String] = []
        var buttons: [(element: AXUIElement, title: String)] = []
        collectControls(in: dialog, depth: 0, paragraphs: &paragraphs, buttons: &buttons)
        guard let index = RemoteDebuggingPrompt.allowButtonIndex(
            title: title, paragraphs: paragraphs, buttonTitles: buttons.map(\.title)
        ) else { return nil }

        let button = buttons[index].element
        let enabled: Bool? = attribute(button, kAXEnabledAttribute)
        var actions: CFArray?
        guard enabled == true, AXUIElementCopyActionNames(button, &actions) == .success,
            (actions as? [String])?.contains(kAXPressAction) == true
        else { return nil }
        return button
    }

    private static func isDialog(_ element: AXUIElement) -> Bool {
        let role: String? = attribute(element, kAXRoleAttribute)
        if role == kAXSheetRole { return true }
        guard role == kAXWindowRole else { return false }
        let subrole: String? = attribute(element, kAXSubroleAttribute)
        let modal: Bool? = attribute(element, kAXModalAttribute)
        return subrole == kAXDialogSubrole || modal == true
    }

    private static func collectControls(
        in element: AXUIElement, depth: Int, paragraphs: inout [String],
        buttons: inout [(element: AXUIElement, title: String)]
    ) {
        guard depth <= 12, let role: String = attribute(element, kAXRoleAttribute) else { return }
        switch role {
        case kAXStaticTextRole:
            if let text: String = attribute(element, kAXValueAttribute) { paragraphs.append(text) }
        case kAXButtonRole:
            if let title: String = attribute(element, kAXTitleAttribute) { buttons.append((element, title)) }
        case kAXWindowRole, kAXSheetRole, kAXGroupRole, kAXScrollAreaRole:
            let children: [AXUIElement] = attribute(element, kAXChildrenAttribute) ?? []
            for child in children {
                collectControls(in: child, depth: depth + 1, paragraphs: &paragraphs, buttons: &buttons)
            }
        default:
            // 网页、文本框及其他控件中的文字不参与审批。
            break
        }
    }

    private static func add(_ dialog: AXUIElement, to dialogs: inout [AXUIElement]) {
        if !dialogs.contains(where: { CFEqual($0, dialog) }) { dialogs.append(dialog) }
    }

    private static func attribute<T>(_ element: AXUIElement, _ name: String) -> T? {
        var result: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, name as CFString, &result) == .success else { return nil }
        return result as? T
    }
}
