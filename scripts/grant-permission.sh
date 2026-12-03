#!/bin/bash
set -euo pipefail

APP="$HOME/Applications/CDP Auto Allow.app"
[[ -d "$APP" ]] || { printf '请先运行 scripts/install.sh。\n' >&2; exit 1; }
/usr/bin/open 'x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility'
printf '如果列表里已有 CDP Auto Allow，请选中它并点击「−」移除旧条目。\n'
printf '点击「+」，按 Cmd+Shift+G，输入下方完整路径并打开开关。\n%s\n' "$APP"
printf '若菜单仍显示需要权限，请退出 CDP Auto Allow，再从 Finder 打开上面的 App。\n'
