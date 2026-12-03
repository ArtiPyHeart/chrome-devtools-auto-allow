#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
STAGE="$(/usr/bin/mktemp -d /tmp/cdp-auto-allow-tests.XXXXXX)"
trap '/bin/rm -rf "$STAGE"' EXIT

/usr/bin/xcrun swiftc -warnings-as-errors -module-cache-path "$STAGE/module-cache" \
  "$ROOT/Sources/RemoteDebuggingPrompt.swift" "$ROOT/test/RemoteDebuggingPromptTests.swift" \
  -o "$STAGE/prompt-tests"
"$STAGE/prompt-tests"
