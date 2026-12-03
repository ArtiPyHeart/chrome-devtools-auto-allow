import Foundation

@main
enum RemoteDebuggingPromptTests {
    static func main() {
        let englishTitle = "Allow remote debugging?"
        let englishBody = [
            "An external app wants full control over this Chrome session.",
            "Only web developers should use it, and only use it with trusted apps.",
        ]
        let chineseTitle = "要允许远程调试吗？"
        let chineseBody = [
            "为进行调试，一款外部应用请求完全控制此 Chrome 会话，包括访问您保存的数据、Cookie 和网站数据，以及前往任意网址。",
            "此功能只应由 Web 开发者开启，且只能与受信任的应用搭配使用。",
        ]
        let match = RemoteDebuggingPrompt.allowButtonIndex
        var failures = 0

        func check(_ name: String, _ actual: Int?, _ expected: Int?) {
            if actual != expected {
                failures += 1
                print("失败：\(name)，预期 \(String(describing: expected))，实际 \(String(describing: actual))")
            }
        }

        check("英文弹窗", match(englishTitle, englishBody, ["Turn off in settings", "Cancel", "Allow"]), 2)
        check("简体中文弹窗", match(chineseTitle, chineseBody, ["在“设置”中关闭", "取消", "允许"]), 2)
        check("正文换行", match(englishTitle, ["An external app wants", "full control.", englishBody[1]], ["Allow"]), 0)
        check("其他弹窗", match("Let DevTools edit files?", englishBody, ["Cancel", "Allow"]), nil)
        check("仅匹配标题", match(chineseTitle, ["一个网站请求打开外部应用。"], ["取消", "允许"]), nil)
        check("正文缺少第二个特征", match(englishTitle, [englishBody[0]], ["Cancel", "Allow"]), nil)
        check("无明确的允许按钮", match(englishTitle, englishBody, ["Cancel", "OK"]), nil)
        check("多个允许按钮", match(chineseTitle, chineseBody, ["允许", "取消", "允许"]), nil)
        check("标题带有额外文字", match(englishTitle + " Example", englishBody, ["Allow"]), nil)
        check("允许按钮采用不同语言", match(chineseTitle, chineseBody, ["Allow"]), nil)

        if failures != 0 { exit(1) }
        print("全部 10 项弹窗匹配测试通过")
    }
}
