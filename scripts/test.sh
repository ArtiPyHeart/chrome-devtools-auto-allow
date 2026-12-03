#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/lib.sh"

require_swift
STAGE="$(/usr/bin/mktemp -d /tmp/cdp-auto-allow-tests.XXXXXX)"
trap '/bin/rm -rf "$STAGE"' EXIT

/usr/bin/xcrun swiftc -warnings-as-errors -module-cache-path "$STAGE/module-cache" \
  "$ROOT/Sources/RemoteDebuggingPrompt.swift" "$ROOT/test/RemoteDebuggingPromptTests.swift" \
  -o "$STAGE/prompt-tests"
"$STAGE/prompt-tests"

test_app="$STAGE/CDP Auto Allow.app"
test_plist="$STAGE/$AGENT_LABEL.plist"
build_bundle "$test_app" "$STAGE/module-cache" "$(bundle_build_id)"
render_launch_agent "$test_plist" "$test_app"

icon_name="$(/usr/bin/plutil -extract CFBundleIconFile raw "$test_app/Contents/Info.plist")"
test "$icon_name" = AppIcon.icns
/usr/bin/cmp "$ROOT/Sources/AppIcon.icns" "$test_app/Contents/Resources/$icon_name"
/usr/bin/iconutil -c iconset "$test_app/Contents/Resources/$icon_name" -o "$STAGE/AppIcon.iconset"
test -f "$STAGE/AppIcon.iconset/icon_16x16.png"
test -f "$STAGE/AppIcon.iconset/icon_512x512@2x.png"
test "$(/usr/bin/plutil -extract ProgramArguments raw "$test_plist")" = 1
test "$(/usr/bin/plutil -extract ProgramArguments.0 raw "$test_plist")" = "$test_app/$APP_EXECUTABLE"
printf 'App 全新构建、签名、图标和登录启动配置测试通过。\n'
