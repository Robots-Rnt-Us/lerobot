#!/usr/bin/env bash
# Activate the LeRobot conda environment on Jetson Orin (SO-101 workflows).
# Source this file:  source scripts/jetson/activate_lerobot.sh

set -euo pipefail

LEROBOT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
MINIFORGE="${MINIFORGE:-$HOME/miniforge3}"

if [[ ! -d "$MINIFORGE/envs/lerobot" ]]; then
  echo "ERROR: conda env 'lerobot' not found at $MINIFORGE/envs/lerobot" >&2
  echo "See docs/setup/JETSON_ORIN_SO101.md for installation." >&2
  return 1 2>/dev/null || exit 1
fi

# ROS workspaces often prepend PYTHONPATH and break the conda env.
unset PYTHONPATH

# shellcheck source=/dev/null
source "$MINIFORGE/bin/activate" lerobot

# CUDA libs: tegra driver + JetPack CUDA 12.6 + cuDNN (pip, if present).
SITE="$(python -c "import site; print(site.getsitepackages()[0])")"
CUDA_LIB="/usr/local/cuda-12.6/targets/aarch64-linux/lib"
CUDNN_LIB="$SITE/nvidia/cudnn/lib"
TEGRA_LIB="/usr/lib/aarch64-linux-gnu/nvidia"
export LD_LIBRARY_PATH="${CUDA_LIB:+${CUDA_LIB}:}${CUDNN_LIB:+${CUDNN_LIB}:}${TEGRA_LIB}${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
export CUDA_MODULE_LOADING="${CUDA_MODULE_LOADING:-LAZY}"

export LEROBOT_ROOT
cd "$LEROBOT_ROOT"

# torchcodec on Jetson aarch64 often fails at runtime (missing libnvrtc). Prefer pyav for viz/train decode.
export LEROBOT_VIDEO_BACKEND="${LEROBOT_VIDEO_BACKEND:-pyav}"

echo "LeRobot $(python -c 'import lerobot; print(lerobot.__version__)') | Python $(python --version 2>&1 | awk '{print $2}') | torch $(python -c 'import torch; print(torch.__version__)') | CUDA $(python -c 'import torch; print(torch.cuda.is_available())') | video ${LEROBOT_VIDEO_BACKEND}"
