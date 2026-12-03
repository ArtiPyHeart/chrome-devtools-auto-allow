#!/bin/bash
set -euo pipefail

if [[ "$(/usr/bin/uname -s)" != Darwin || "$EUID" == 0 ]]; then
  printf '请在 Mac 的桌面会话中，以当前登录用户运行安装脚本。\n' >&2
  exit 1
fi
source "$(dirname "$0")/lib.sh"
require_swift
if ! /bin/launchctl print "$DOMAIN" >/dev/null 2>&1; then
  printf '找不到当前用户的 macOS 桌面会话。请登录桌面后在终端中重新运行安装脚本。\n' >&2
  exit 1
fi

# 在停止现有版本前完成编译、签名和启动配置校验。
STAGE="$(/usr/bin/mktemp -d /tmp/cdp-auto-allow.XXXXXX)"
trap '/bin/rm -rf "$STAGE"' EXIT
STAGED_APP="$STAGE/CDP Auto Allow.app"
STAGED_PLIST="$STAGE/$AGENT_LABEL.plist"
build_id="$(bundle_build_id)"
new_build=true

if [[ -f "$APP/Contents/Resources/build-id" ]] &&
   [[ "$(/bin/cat "$APP/Contents/Resources/build-id")" == "$build_id" ]] &&
   /usr/bin/codesign --verify --strict "$APP" 2>/dev/null; then
  new_build=false
fi

if $new_build; then
  build_bundle "$STAGED_APP" "$STAGE/module-cache" "$build_id"
fi
render_launch_agent "$STAGED_PLIST" "$APP"

if $new_build || ! /usr/bin/cmp -s "$STAGED_PLIST" "$AGENT_PLIST"; then
  if /bin/launchctl print "$SERVICE" >/dev/null 2>&1; then
    /bin/launchctl bootout "$SERVICE"
  fi
  /bin/mkdir -p "$(dirname "$APP")" "$(dirname "$AGENT_PLIST")"
  if $new_build; then
    if [[ -e "$APP" ]]; then
      stop_app
      /bin/mv "$APP" "$STAGE/previous.app"
    fi
    if ! /bin/mv "$STAGED_APP" "$APP"; then
      if [[ -d "$STAGE/previous.app" ]]; then /bin/mv "$STAGE/previous.app" "$APP"; fi
      exit 1
    fi
  fi
  /bin/mv -f "$STAGED_PLIST" "$AGENT_PLIST"
fi

if /bin/launchctl print "$SERVICE" >/dev/null 2>&1; then
  if [[ -z "$(running_app_pids)" ]]; then /bin/launchctl kickstart "$SERVICE"; fi
else
  stop_app
  /bin/launchctl bootstrap "$DOMAIN" "$AGENT_PLIST"
fi

printf '已安装 %s\n运行 ./scripts/grant-permission.sh 可打开权限设置。\n' "$APP"
if $new_build && [[ -d "$STAGE/previous.app" ]]; then
  printf 'App 签名已更新。如果菜单仍提示需要权限，请移除旧授权条目再添加新版。\n'
fi
