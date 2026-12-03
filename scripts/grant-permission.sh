#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/lib.sh"

[[ -d "$APP" ]] || { printf '请先运行 ./scripts/install.sh。\n' >&2; exit 1; }
/usr/bin/open 'x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility'
printf '点击「+」，按 Cmd+Shift+G，输入下方完整路径并打开开关。\n%s\n' "$APP"
printf '如果已有条目但菜单仍提示需要权限，请点「−」移除旧条目，再添加上面的 App。\n'
