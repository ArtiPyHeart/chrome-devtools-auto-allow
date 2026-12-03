#!/bin/bash
set -euo pipefail

APP="$HOME/Applications/CDP Auto Allow.app"
SERVICE="gui/$(/usr/bin/id -u)/com.local.cdp-auto-allow"

/usr/bin/codesign --verify --strict "$APP"
printf 'App 签名校验通过：%s\n' "$APP"
if ! /bin/launchctl print "$SERVICE" | /usr/bin/awk '
    /state =|pid =|last exit code =/ { print }
'; then
  printf '读取 LaunchAgent 状态失败。\n' >&2
  exit 1
fi
printf 'App 的辅助功能授权和开启状态以菜单栏显示为准。\n'
