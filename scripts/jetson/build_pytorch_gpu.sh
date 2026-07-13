#!/usr/bin/env bash
# Build PyTorch with CUDA for Jetson Orin (optional — for GPU training).
#
# Usage:
#   source scripts/jetson/activate_lerobot.sh
#   bash scripts/jetson/build_pytorch_gpu.sh
#
# This is a long one-time build. See NVIDIA / Jetson AI Lab docs for the latest
# recommended wheel index for your JetPack version before running.

set -euo pipefail

BUILD_DIR="${BUILD_DIR:-$HOME/src/pytorch-jetson-build}"
PYTORCH_TAG="${PYTORCH_TAG:-v2.5.1}"
NUM_JOBS="${NUM_JOBS:-$(nproc)}"

echo "=== Jetson PyTorch GPU build ==="
echo "Build dir: $BUILD_DIR"
echo "PyTorch tag: $PYTORCH_TAG"
echo "Parallel jobs: $NUM_JOBS"
echo ""
echo "For many JetPack 6 setups, a prebuilt wheel is faster than a source build:"
echo "  pip install --index-url https://pypi.jetson-ai-lab.io/jp6/cu126 torchvision==0.20.1"
echo ""
read -r -p "Continue with source build? [y/N] " reply
if [[ ! "$reply" =~ ^[Yy]$ ]]; then
  echo "Aborted."
  exit 0
fi

mkdir -p "$BUILD_DIR"
cd "$BUILD_DIR"

if [[ ! -d pytorch ]]; then
  git clone --recursive --branch "$PYTORCH_TAG" https://github.com/pytorch/pytorch.git
fi
cd pytorch
git fetch --tags
git checkout "$PYTORCH_TAG"
git submodule sync
git submodule update --init --recursive

export USE_CUDA=1
export USE_CUDNN=1
export USE_NCCL=0
export USE_DISTRIBUTED=0
export USE_MKLDNN=0
export USE_QNNPACK=0
export USE_PYTORCH_QNNPACK=0
export USE_XNNPACK=0
export BUILD_TEST=0
export MAX_JOBS="$NUM_JOBS"

python setup.py bdist_wheel
WHEEL="$(ls -1 dist/*.whl | tail -1)"
pip install --force-reinstall "$WHEEL"

echo ""
echo "=== Done ==="
echo "Installed: $WHEEL"
echo "Verify: python -c \"import torch; print(torch.__version__, torch.cuda.is_available())\""
echo "Install matching torchvision, e.g.:"
echo "  pip install --index-url https://pypi.jetson-ai-lab.io/jp6/cu126 torchvision==0.20.1"
