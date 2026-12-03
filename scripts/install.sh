#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$HOME/Applications/CDP Auto Allow.app"
PLIST="$HOME/Library/LaunchAgents/com.local.cdp-auto-allow.plist"
DOMAIN="gui/$(/usr/bin/id -u)"
SERVICE="$DOMAIN/com.local.cdp-auto-allow"

# 先完成编译、签名和配置校验，再替换正在使用的版本。
STAGE="$(/usr/bin/mktemp -d /tmp/cdp-auto-allow.XXXXXX)"
trap '/bin/rm -rf "$STAGE"' EXIT
STAGED_APP="$STAGE/CDP Auto Allow.app"
STAGED_PLIST="$STAGE/com.local.cdp-auto-allow.plist"
NEW_BUILD=true
SWIFT_FLAGS=(-O -warnings-as-errors)

# 安装脚本改动不影响 App 的签名，避免因此让 macOS 保存的授权失效。
build_id="$(
  cd "$ROOT"
  { printf '%s\n' "${SWIFT_FLAGS[@]}"; /usr/bin/shasum -a 256 Sources/*.swift Sources/Info.plist Sources/AppIcon.icns; } |
    /usr/bin/shasum -a 256
)"
if [[ -f "$APP/Contents/Resources/build-id" ]] &&
   [[ "$(/bin/cat "$APP/Contents/Resources/build-id")" == "$build_id" ]] &&
   /usr/bin/codesign --verify --strict "$APP" 2>/dev/null; then
  NEW_BUILD=false
fi

if $NEW_BUILD; then
  /bin/mkdir -p "$STAGED_APP/Contents/MacOS" "$STAGED_APP/Contents/Resources"
  /bin/cp "$ROOT/Sources/Info.plist" "$STAGED_APP/Contents/Info.plist"
  /bin/cp "$ROOT/Sources/AppIcon.icns" "$STAGED_APP/Contents/Resources/AppIcon.icns"
  /usr/bin/xcrun swiftc "${SWIFT_FLAGS[@]}" -module-cache-path "$STAGE/module-cache" \
    "$ROOT"/Sources/*.swift -o "$STAGED_APP/Contents/MacOS/CDPAutoAllow"
  /usr/bin/plutil -lint "$STAGED_APP/Contents/Info.plist"
  printf '%s\n' "$build_id" > "$STAGED_APP/Contents/Resources/build-id"
  /usr/bin/codesign --force --sign - "$STAGED_APP"
  /usr/bin/codesign --verify --strict "$STAGED_APP"
fi

/bin/cp "$ROOT/launchd/com.local.cdp-auto-allow.plist" "$STAGED_PLIST"
/usr/bin/plutil -insert ProgramArguments -string "$APP/Contents/MacOS/CDPAutoAllow" -append "$STAGED_PLIST"
/usr/bin/plutil -lint "$STAGED_PLIST"

if $NEW_BUILD || ! /usr/bin/cmp -s "$STAGED_PLIST" "$PLIST"; then
  if /bin/launchctl print "$SERVICE" >/dev/null 2>&1; then
    /bin/launchctl bootout "$SERVICE"
  fi
  /bin/mkdir -p "$(dirname "$APP")" "$(dirname "$PLIST")"
  if $NEW_BUILD; then
    if [[ -e "$APP" ]]; then
      /bin/bash "$ROOT/scripts/stop-app.sh" "$APP"
      /bin/mv "$APP" "$STAGE/previous.app"
    fi
    if ! /bin/mv "$STAGED_APP" "$APP"; then
      if [[ -d "$STAGE/previous.app" ]]; then /bin/mv "$STAGE/previous.app" "$APP"; fi
      exit 1
    fi
  fi
  /bin/mv -f "$STAGED_PLIST" "$PLIST"
fi

if /bin/launchctl print "$SERVICE" >/dev/null 2>&1; then
  /bin/launchctl kickstart "$SERVICE"
else
  /bin/launchctl bootstrap "$DOMAIN" "$PLIST"
fi

printf '已安装 %s\n可运行 scripts/grant-permission.sh 打开权限设置并查看授权步骤。\n' "$APP"
if $NEW_BUILD; then
  printf '如果旧版已经获得授权，请在权限设置中移除旧条目并添加本次安装的 App。\n'
fi
