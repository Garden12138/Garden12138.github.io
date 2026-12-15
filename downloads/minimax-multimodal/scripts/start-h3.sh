#!/usr/bin/env bash
set -Eeuo pipefail

H3_HOME="$HOME/ai-services/minimax-h3"
COMFY_HOME="$H3_HOME/ComfyUI"

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate minimax-h3

export CUDA_DEVICE_ORDER=PCI_BUS_ID
export CUDA_VISIBLE_DEVICES=0

export OMP_NUM_THREADS=4
export MKL_NUM_THREADS=4
export OPENBLAS_NUM_THREADS=4

export HF_HUB_OFFLINE=1
export HF_DATASETS_OFFLINE=1

export HF_HOME="$H3_HOME/cache/huggingface"
export XDG_CACHE_HOME="$H3_HOME/cache/xdg"
export TORCH_HOME="$H3_HOME/cache/torch"

mkdir -p \
  "$HF_HOME" \
  "$XDG_CACHE_HOME" \
  "$TORCH_HOME"

cd "$COMFY_HOME"

exec nice -n 10 ionice -c 2 -n 7 \
  python main.py \
    --listen 0.0.0.0 \
    --port 8189 \
    --lowvram \
    --reserve-vram 2 \
    --disable-pinned-memory
