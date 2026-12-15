#!/usr/bin/env bash
# [REFERENCE_REBUILT] 根据 35 现网进程参数重建的参考启动脚本。
# 不是历史仓库脚本原文。本轮仅 bash -n，未实际执行。
# 对应服务：35 Music3 ComfyUI :8191 / 单卡 / conda minimax-music3
set -Eeuo pipefail

MUSIC_HOME="$HOME/ai-services/minimax-music3"
COMFY_HOME="$MUSIC_HOME/ComfyUI"
PORT=8191
LOG_DIR="$MUSIC_HOME/logs"
PID_FILE="$MUSIC_HOME/run/comfyui-8191.pid"
CONDA_BASE="/mnt/data/miniconda3"
PYTHON_BIN="$CONDA_BASE/envs/minimax-music3/bin/python"

mkdir -p "$LOG_DIR" "$MUSIC_HOME/run"

if [[ -f "$PID_FILE" ]]; then
  OLD_PID="$(tr -d '[:space:]' < "$PID_FILE")"
  if [[ "$OLD_PID" =~ ^[0-9]+$ ]] && kill -0 "$OLD_PID" >/dev/null 2>&1; then
    CMD="$(tr '\0' ' ' < /proc/$OLD_PID/cmdline 2>/dev/null || true)"
    if [[ "$CMD" == *"main.py"* && "$CMD" == *"--port ${PORT}"* ]]; then
      echo "Music3 ComfyUI already running as pid $OLD_PID. Refusing to start another." >&2
      exit 1
    fi
  fi
  rm -f "$PID_FILE"
fi

if ss -lntp 2>/dev/null | grep -qE ":${PORT}\b"; then
  echo "Port ${PORT} is already in use. Refusing to start." >&2
  exit 1
fi

if [[ ! -x "$PYTHON_BIN" ]]; then
  # shellcheck disable=SC1091
  source "$CONDA_BASE/etc/profile.d/conda.sh"
  conda activate minimax-music3
  PYTHON_BIN="python"
fi

cd "$COMFY_HOME"
nohup "$PYTHON_BIN" -u main.py \
  --listen 0.0.0.0 \
  --port "$PORT" \
  --disable-dynamic-vram \
  --disable-async-offload \
  >> "$LOG_DIR/comfyui-8191.log" 2>&1 &
echo $! > "$PID_FILE"
echo "Started Music3 ComfyUI pid=$(cat "$PID_FILE") log=$LOG_DIR/comfyui-8191.log"
