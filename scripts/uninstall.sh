#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/lib.sh"

if /bin/launchctl print "$SERVICE" >/dev/null 2>&1; then
  /bin/launchctl bootout "$SERVICE"
fi
stop_app
if [[ -e "$APP" || -e "$AGENT_PLIST" ]]; then
  /bin/mkdir -p "$HOME/.Trash"
  trash="$(/usr/bin/mktemp -d "$HOME/.Trash/$(/bin/date +%Y%m%d-%H%M%S)-cdp-auto-allow.XXXXXX")"
  if [[ -e "$APP" ]]; then /bin/mv "$APP" "$trash/"; fi
  if [[ -e "$AGENT_PLIST" ]]; then /bin/mv "$AGENT_PLIST" "$trash/"; fi
  printf 'App 和启动项的恢复路径：%s\n' "$trash"
fi
printf '可在系统设置的辅助功能或「设备控制和数据访问」页面移除 CDP Auto Allow 授权。\n'
