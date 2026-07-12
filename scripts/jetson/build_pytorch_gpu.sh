#!/usr/bin/env bash
# Build GPU-enabled PyTorch 2.8 for Python 3.12 on Jetson (JetPack 6.x / CUDA 12.6).
# This is a long one-time build (~2–4 hours on Orin AGX). Run inside the lerobot conda env.
#
# Reference: https://forums.developer.nvidia.com/t/build-pytorch-2-8-with-cuda-numpy-2-on-jetpack-6-2/368698
#
# Usage:
#   source scripts/jetson/activate_lerobot.sh
#   bash scripts/jetson/build_pytorch_gpu.sh

set -euo pipefail

TORCH_TAG="${TORCH_TAG:-v2.8.0}"
CUDA_ARCH="${CUDA_ARCH:-8.7}"  # Jetson AGX Orin; use `jtop` → GPU → CC to confirm
BUILD_DIR="${BUILD_DIR:-$HOME/src/pytorch-jetson-build}"
WHEEL_DIR="${WHEEL_DIR:-$HOME/wheels}"

echo "==> PyTorch GPU build for Jetson"
echo "    tag=$TORCH_TAG  CUDA_ARCH=$CUDA_ARCH  build_dir=$BUILD_DIR"

sudo apt-get update
sudo apt-get install -y \
  build-essential cmake ninja-build git ccache \
  libopenblas-dev libopenmpi-dev libomp-dev \
  python3-dev

mkdir -p "$BUILD_DIR" "$WHEEL_DIR"
cd "$BUILD_DIR"

if [[ ! -d pytorch ]]; then
  git clone --recursive --branch "$TORCH_TAG" https://github.com/pytorch/pytorch.git
fi
cd pytorch
git fetch --tags
git checkout "$TORCH_TAG"
git submodule sync
git submodule update --init --recursive

pip install -r requirements.txt
pip install "numpy>=2.0.0,<2.3.0"

export USE_CUDA=1
export USE_CUDNN=1
export USE_CUSPARSELT=1
export USE_CUDSS=1
export USE_CUFILE=1
export TORCH_CUDA_ARCH_LIST="$CUDA_ARCH"
export USE_DISTRIBUTED=1
export USE_FLASH_ATTENTION=1
export USE_MEM_EFF_ATTENTION=1
export USE_TENSORRT=0
export MAX_JOBS="${MAX_JOBS:-$(nproc)}"

python setup.py bdist_wheel
cp dist/torch-*.whl "$WHEEL_DIR/"

echo "==> Wheel written to $WHEEL_DIR"
echo "Install with:"
echo "  pip uninstall -y torch torchvision"
echo "  pip install $WHEEL_DIR/torch-*.whl"
echo "  pip install --index-url https://pypi.jetson-ai-lab.io/jp6/cu126 torchvision==0.23.0"
