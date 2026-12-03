#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/lib.sh"

[[ -d "$APP" ]] || { printf '未找到已安装的 App。请运行 ./scripts/install.sh。\n' >&2; exit 1; }
/usr/bin/codesign --verify --strict "$APP"
printf 'App 签名有效：%s\n' "$APP"

status=0
if /bin/launchctl print "$SERVICE" >/dev/null 2>&1; then
  printf '登录启动项已加载。\n'
else
  printf '登录启动项未加载。可运行 ./scripts/install.sh 恢复。\n'
  status=1
fi

app_pids="$(running_app_pids)"
if [[ -n "$app_pids" ]]; then
  printf '菜单栏 App 正在运行，PID：%s\n' "$app_pids"
else
  printf '菜单栏 App 未运行。可在 Finder 打开已安装的 App。\n'
fi
printf '从菜单栏「CDP 开」或「CDP 关」查看权限和批准状态。\n'
exit "$status"
