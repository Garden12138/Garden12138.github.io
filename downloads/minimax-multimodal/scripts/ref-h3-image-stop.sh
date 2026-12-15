#!/usr/bin/env bash
# [REFERENCE_REBUILT] 根据 104 现网参数重建的参考停止脚本。未实际执行。
# 仅停止明确监听 :8190 且 cmdline 含 main.py 的 H3 Image ComfyUI 进程。
set -Eeuo pipefail

PORT=8190
IMAGE_HOME="$HOME/ai-services/minimax-h3-image"
PID_FILE="$IMAGE_HOME/run/comfyui-8190.pid"

find_target_pids() {
  if command -v ss >/dev/null 2>&1; then
    ss -lntp 2>/dev/null | awk -v P=":${PORT}" '$4 ~ P {print}' | sed -n 's/.*pid=\([0-9][0-9]*\).*/\1/p' | awk 'NF && !seen[$0]++'
  fi
}

is_h3_image() {
  local pid="$1" cmd cwd
  cmd="$(tr '\0' ' ' < /proc/$pid/cmdline 2>/dev/null || true)"
  cwd="$(readlink /proc/$pid/cwd 2>/dev/null || true)"
  [[ "$cmd" == *"main.py"* && "$cmd" == *"--port ${PORT}"* && "$cwd" == *"minimax-h3-image/ComfyUI"* ]]
}

PIDS=()
if [[ -f "$PID_FILE" ]]; then
  CAND="$(tr -d '[:space:]' < "$PID_FILE")"
  if [[ "$CAND" =~ ^[0-9]+$ ]] && kill -0 "$CAND" >/dev/null 2>&1 && is_h3_image "$CAND"; then
    PIDS+=("$CAND")
  fi
fi
while read -r p; do
  [[ -n "$p" ]] || continue
  if is_h3_image "$p"; then
    PIDS+=("$p")
  fi
done < <(find_target_pids)

if [[ ${#PIDS[@]} -eq 0 ]]; then
  echo "No verified H3 Image ComfyUI process on :${PORT}."
  rm -f "$PID_FILE"
  exit 0
fi

for pid in "${PIDS[@]}"; do
  echo "Sending SIGTERM to verified H3 Image pid $pid"
  kill -TERM "$pid" || true
done

for _ in $(seq 1 20); do
  alive=0
  for pid in "${PIDS[@]}"; do
    if kill -0 "$pid" >/dev/null 2>&1; then alive=1; fi
  done
  [[ "$alive" -eq 0 ]] && break
  sleep 0.5
done

rm -f "$PID_FILE"
echo "Stop attempt finished. Did not use SIGKILL / pkill python."
