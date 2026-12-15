#!/usr/bin/env bash
# [REFERENCE_REBUILT] H3 Video 现网有 start-h3.sh，但仓库无对称 stop。
# 本脚本按 :8189 + cwd=minimax-h3/ComfyUI 身份校验后 SIGTERM。未实际执行。
set -Eeuo pipefail
PORT=8189

is_h3_video() {
  local pid="$1" cmd cwd
  cmd="$(tr '\0' ' ' < /proc/$pid/cmdline 2>/dev/null || true)"
  cwd="$(readlink /proc/$pid/cwd 2>/dev/null || true)"
  [[ "$cmd" == *"main.py"* && "$cmd" == *"--port ${PORT}"* && "$cwd" == *"minimax-h3/ComfyUI"* && "$cwd" != *"minimax-h3-image"* ]]
}

PIDS=()
while read -r p; do
  [[ -n "$p" ]] || continue
  if is_h3_video "$p"; then PIDS+=("$p"); fi
done < <(ss -lntp 2>/dev/null | awk -v P=":${PORT}" '$4 ~ P {print}' | sed -n 's/.*pid=\([0-9][0-9]*\).*/\1/p' | awk 'NF && !seen[$0]++')

if [[ ${#PIDS[@]} -eq 0 ]]; then
  echo "No verified H3 Video ComfyUI on :${PORT}."
  exit 0
fi
for pid in "${PIDS[@]}"; do
  echo "Sending SIGTERM to verified H3 Video pid $pid"
  kill -TERM "$pid" || true
done
echo "Stop attempt finished. Did not use SIGKILL / pkill python."
