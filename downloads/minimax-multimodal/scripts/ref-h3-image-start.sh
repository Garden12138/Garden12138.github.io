#!/usr/bin/env bash
# [REFERENCE_REBUILT] 根据 104 现网进程参数重建的参考启动脚本。
# 不是历史仓库脚本原文。本轮仅做 bash -n 语法检查，未实际执行启停。
# 对应服务：104 H3 Image ComfyUI :8190 / GPU2 / conda minimax-h3-image
set -Eeuo pipefail

IMAGE_HOME="$HOME/ai-services/minimax-h3-image"
COMFY_HOME="$IMAGE_HOME/ComfyUI"
PORT=8190
LOG_DIR="$IMAGE_HOME/logs"
PID_FILE="$IMAGE_HOME/run/comfyui-8190.pid"
PYTHON_BIN="$HOME/miniconda3/envs/minimax-h3-image/bin/python"

mkdir -p "$LOG_DIR" "$IMAGE_HOME/run"

if [[ -f "$PID_FILE" ]]; then
  OLD_PID="$(tr -d '[:space:]' < "$PID_FILE")"
  if [[ "$OLD_PID" =~ ^[0-9]+$ ]] && kill -0 "$OLD_PID" >/dev/null 2>&1; then
    CMD="$(tr '\0' ' ' < /proc/$OLD_PID/cmdline 2>/dev/null || true)"
    if [[ "$CMD" == *"main.py"* && "$CMD" == *"--port ${PORT}"* ]]; then
      echo "H3 Image ComfyUI already running as pid $OLD_PID. Refusing to start another." >&2
      exit 1
    fi
  fi
  rm -f "$PID_FILE"
fi

if ss -lntp 2>/dev/null | grep -qE ":${PORT}\b"; then
  echo "Port ${PORT} is already in use. Refusing to start." >&2
  exit 1
fi

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate minimax-h3-image

export CUDA_DEVICE_ORDER=PCI_BUS_ID
export CUDA_VISIBLE_DEVICES=2

cd "$COMFY_HOME"
nohup "$PYTHON_BIN" -u main.py \
  --listen 0.0.0.0 \
  --port "$PORT" \
  --lowvram \
  --reserve-vram 2 \
  >> "$LOG_DIR/comfyui-8190.log" 2>&1 &
echo $! > "$PID_FILE"
echo "Started H3 Image ComfyUI pid=$(cat "$PID_FILE") log=$LOG_DIR/comfyui-8190.log"
