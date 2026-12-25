#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GREETER_DATA="$(mktemp -d)"
export GREETER_DATA
trap 'rm -rf "$GREETER_DATA"' EXIT

"$ROOT/iris/greeter/post-apply.sh"
echo "Any password is wrong except 'open'. Esc goes back to the clock, and from there closes this."
env -u GREETD_SOCK qs -p "$ROOT/quickshell/greeter.qml"
