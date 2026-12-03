#!/bin/bash
set -euo pipefail

APP_EXECUTABLE="$1/Contents/MacOS/CDPAutoAllow"
USER_ID="$(/usr/bin/id -u)"

# 通过 Finder 重新打开的 App 可能独立于登录启动项运行。
for app_pid in $(/usr/bin/pgrep -u "$USER_ID" -x CDPAutoAllow || true); do
  command_line="$(/bin/ps -p "$app_pid" -o command=)" || continue
  if [[ "$command_line" == "$APP_EXECUTABLE" || "$command_line" == "$APP_EXECUTABLE "* ]]; then
    /bin/kill -TERM "$app_pid"
  fi
done
