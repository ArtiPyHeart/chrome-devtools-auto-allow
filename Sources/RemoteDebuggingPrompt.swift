import Foundation

enum RemoteDebuggingPrompt {
    private struct Wording {
        let title: String
        let bodyMarkers: [String]
        let allowButton: String
    }

    // 英文取自 Chromium 的弹窗资源，简体中文已在 macOS Chrome 上采集核对。
    private static let knownWording = [
        Wording(
            title: "Allow remote debugging?",
            bodyMarkers: ["external app wants full control", "only use it with trusted apps"],
            allowButton: "Allow"
        ),
        Wording(
            title: "要允许远程调试吗？",
            bodyMarkers: ["外部应用请求完全控制此 Chrome 会话", "受信任的应用搭配使用"],
            allowButton: "允许"
        ),
    ]

    static func allowButtonIndex(title: String, paragraphs: [String], buttonTitles: [String]) -> Int? {
        guard let wording = knownWording.first(where: { $0.title == normalize(title) }) else { return nil }
        let body = normalize(paragraphs.joined(separator: " "))
        guard wording.bodyMarkers.allSatisfy({ body.contains($0) }) else { return nil }

        let matches = buttonTitles.indices.filter { normalize(buttonTitles[$0]) == wording.allowButton }
        return matches.count == 1 ? matches.first : nil
    }

    static func recognizesTitle(_ title: String) -> Bool {
        knownWording.contains { $0.title == normalize(title) }
    }

    private static func normalize(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}
