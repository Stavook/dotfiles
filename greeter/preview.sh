#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GREETER_DATA="$(mktemp -d)"
export GREETER_DATA
trap 'rm -rf "$GREETER_DATA"' EXIT

"$ROOT/iris/greeter/post-apply.sh"
env -u GREETD_SOCK qs -p "$ROOT/quickshell/greeter.qml"
