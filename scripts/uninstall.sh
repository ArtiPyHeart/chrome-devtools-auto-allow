#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$HOME/Applications/CDP Auto Allow.app"
PLIST="$HOME/Library/LaunchAgents/com.local.cdp-auto-allow.plist"
SERVICE="gui/$(/usr/bin/id -u)/com.local.cdp-auto-allow"

if /bin/launchctl print "$SERVICE" >/dev/null 2>&1; then
  /bin/launchctl bootout "$SERVICE"
fi
/bin/bash "$ROOT/scripts/stop-app.sh" "$APP"
if [[ -e "$APP" || -e "$PLIST" ]]; then
  TRASH="$(/usr/bin/mktemp -d "$HOME/.Trash/$(/bin/date +%Y%m%d-%H%M%S)-cdp-auto-allow.XXXXXX")"
  if [[ -e "$APP" ]]; then /bin/mv "$APP" "$TRASH/"; fi
  if [[ -e "$PLIST" ]]; then /bin/mv "$PLIST" "$TRASH/"; fi
  printf '已移至回收站：%s\n' "$TRASH"
fi
printf '可在系统设置的「隐私与安全性 → 辅助功能」中移除 CDP Auto Allow 条目。\n'
