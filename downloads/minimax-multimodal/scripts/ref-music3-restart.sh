#!/usr/bin/env bash
# [REFERENCE_REBUILT] 参考重启脚本：先 stop 再 start。未实际执行。
set -Eeuo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
"$DIR/ref-music3-stop.sh"
sleep 1
"$DIR/ref-music3-start.sh"
