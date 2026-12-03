#!/bin/bash

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP="$HOME/Applications/CDP Auto Allow.app"
APP_EXECUTABLE="Contents/MacOS/CDPAutoAllow"
AGENT_LABEL="com.local.cdp-auto-allow"
AGENT_PLIST="$HOME/Library/LaunchAgents/$AGENT_LABEL.plist"
DOMAIN="gui/$(/usr/bin/id -u)"
SERVICE="$DOMAIN/$AGENT_LABEL"
SWIFT_FLAGS=(-O -warnings-as-errors)

require_swift() {
  if ! /usr/bin/xcode-select -p >/dev/null 2>&1 || ! /usr/bin/xcrun --find swiftc >/dev/null 2>&1; then
    printf '需要可用的 Apple Swift 编译器。请运行 xcode-select --install，安装完成后再重试。\n' >&2
    exit 1
  fi
}

bundle_build_id() (
  # 安装脚本改动不影响签名，避免因此让 macOS 保存的授权失效。
  cd "$ROOT"
  { printf '%s\n' "${SWIFT_FLAGS[@]}"; /usr/bin/shasum -a 256 Sources/*.swift Sources/Info.plist Sources/AppIcon.icns; } |
    /usr/bin/shasum -a 256
)

build_bundle() {
  local bundle="$1" module_cache="$2" build_id="$3"
  /bin/mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources"
  /bin/cp "$ROOT/Sources/Info.plist" "$bundle/Contents/Info.plist"
  /bin/cp "$ROOT/Sources/AppIcon.icns" "$bundle/Contents/Resources/AppIcon.icns"
  /usr/bin/plutil -lint "$bundle/Contents/Info.plist"
  /usr/bin/xcrun swiftc "${SWIFT_FLAGS[@]}" -module-cache-path "$module_cache" \
    "$ROOT"/Sources/*.swift -o "$bundle/$APP_EXECUTABLE"
  printf '%s\n' "$build_id" > "$bundle/Contents/Resources/build-id"
  /usr/bin/codesign --force --sign - "$bundle"
  /usr/bin/codesign --verify --strict "$bundle"
}

render_launch_agent() {
  local plist="$1" app="$2"
  /bin/cp "$ROOT/launchd/$AGENT_LABEL.plist" "$plist"
  /usr/bin/plutil -insert ProgramArguments -string "$app/$APP_EXECUTABLE" -append "$plist"
  /usr/bin/plutil -lint "$plist"
}

running_app_pids() {
  local app_pid command_line executable="$APP/$APP_EXECUTABLE"
  # 通过 Finder 打开的进程可能独立于登录启动项运行。
  for app_pid in $(/usr/bin/pgrep -u "$(/usr/bin/id -u)" -x CDPAutoAllow || true); do
    command_line="$(/bin/ps -p "$app_pid" -o command=)" || continue
    if [[ "$command_line" == "$executable" || "$command_line" == "$executable "* ]]; then
      printf '%s\n' "$app_pid"
    fi
  done
}

stop_app() {
  local app_pid
  for app_pid in $(running_app_pids); do
    /bin/kill -TERM "$app_pid" 2>/dev/null || ! /bin/kill -0 "$app_pid" 2>/dev/null
  done
}
