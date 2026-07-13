# Jetson Orin AGX + SO-101 Leader/Follower Setup (Robots-Rnt-Us)

Replicable setup for **teleop, ACT data collection, and training** on this Jetson.

| Item | This machine |
|------|----------------|
| **Board** | NVIDIA Jetson AGX Orin Developer Kit (64 GB) |
| **JetPack / L4T** | R36.5 (`# R36 (release), REVISION: 5.0`) |
| **Kernel** | `5.15.185-tegra` |
| **CUDA (driver)** | 12.6 |
| **OS** | Ubuntu 22.04 (Jammy), **GLIBC 2.35** |
| **Repo** | [`~/Documents/Github/lerobot`](.) — LeRobot **v0.4.0** (branch `jetson-so101`) |
| **Robot** | SO-101 leader + follower (`sam_leader` / `sam_follower`) |
| **Camera** | Intel RealSense D435i via **OpenCV** on `/dev/video0` |
| **Serial** | Prefer `/dev/serial/by-id/...` (ACM numbers swap on reboot) |

---

## 0. Quick start (already installed on this machine)

Daily cheat sheet: [`DAILY_START.md`](DAILY_START.md)  
Robot copy-paste commands: [`SAM_SO101_COMMANDS.md`](SAM_SO101_COMMANDS.md)

```bash
cd ~/Documents/Github/lerobot
git checkout jetson-so101
source scripts/jetson/activate_lerobot.sh
```

Expected line:

```text
LeRobot 0.4.0 | Python 3.12.x | torch 2.x.x | CUDA False | video pyav
```

(`CUDA True` only after the optional GPU PyTorch build in §6.)

Hardware / calibration already present:

| Arm | Stable port | Calibration ID |
|-----|-------------|----------------|
| **Follower** | `/dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042535-if00` | `sam_follower` |
| **Leader** | `/dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042348-if00` | `sam_leader` |

Calibrations live under `~/.cache/huggingface/lerobot/calibration/`.  
Datasets live under `datasets/` in this repo (gitignored).

Daily command cheatsheet: [`SAM_SO101_COMMANDS.md`](SAM_SO101_COMMANDS.md).

---

## 1. Overview

| Workflow | Status on this Jetson |
|----------|------------------------|
| Motor setup, calibration, teleop, recording | **Ready** |
| Local dataset viz / replay | **Ready** |
| Hub upload | Optional (`hf auth login`) |
| ACT training (CPU) | Works (slow) |
| ACT training (GPU) | Needs one-time PyTorch source build (§6) |
| Native `pyrealsense2` | **Not used** — Jammy GLIBC 2.35; use OpenCV on `/dev/video0` |

**Why v0.4.0 on Jetson:** newer LeRobot releases pull dependencies (Python 3.12-only paths, torch 2.8+, etc.) that are painful or unsupported on aarch64/JetPack. v0.4.0 is the tested baseline for this hardware.

**Recording tips:**

1. Use **`lerobot-record`** for ACT demos — not `lerobot-teleoperate` with cameras for “preview.”
2. Keep **`--display_data=false`** while recording (Rerun preview slows the control loop).
3. Keep camera + dataset at **30 FPS**, 640×480. Do not drop camera FPS to 6/15 — that makes the follower choppy.
4. Finish episodes cleanly (timer or **Right arrow**). **Ctrl+C** mid-episode leaves `total_episodes: 0` and viz/replay fail.
5. Prefer **`/dev/serial/by-id/...`** over `/dev/ttyACM*`.

---

## 2. One-time system packages

```bash
sudo apt-get update
sudo apt-get install -y \
  git git-lfs curl wget build-essential cmake pkg-config \
  ffmpeg v4l-utils \
  libopenblas-dev libopenmpi-dev libomp-dev \
  python3-pip python3-dev python3-venv \
  libevdev-dev libusb-1.0-0-dev udev
```

```bash
groups | grep dialout
# If missing: sudo usermod -aG dialout $USER  # then log out/in
```

Optional udev rule:

```bash
sudo tee /etc/udev/rules.d/99-so101-arms.rules >/dev/null <<'EOF'
SUBSYSTEM=="tty", ATTRS{idVendor}=="1a86", ATTRS{idProduct}=="55d3", MODE="0666", GROUP="dialout"
EOF
sudo udevadm control --reload-rules && sudo udevadm trigger
```

---

## 3. Clone and pin v0.4.0

```bash
mkdir -p ~/Documents/Github && cd ~/Documents/Github
git clone https://github.com/Robots-Rnt-Us/lerobot.git   # or use existing checkout
cd lerobot
git fetch --tags
git checkout v0.4.0
git switch -c jetson-so101    # local branch for Jetson-specific docs/patches
git lfs install && git lfs pull
```

On this machine remotes include Hugging Face `origin` and `robots-rnt-us`.

---

## 4. Python environment (Miniforge + conda)

Already created as conda env `lerobot`. Recreate only if needed:

```bash
# Miniforge aarch64 → ~/miniforge3
conda create -y -n lerobot python=3.12 pip "setuptools>=71,<81"
conda activate lerobot
cd ~/Documents/Github/lerobot
pip install --upgrade pip wheel
pip install "numpy>=1.24,<2.3"
pip install "torch>=2.2.1,<2.8.0" "torchvision>=0.21.0,<0.23.0"
pip install -e ".[feetech]"
```

Do **not** `pip install pyrealsense2` on Jammy (GLIBC mismatch). Use OpenCV on `/dev/video0` instead of the `intelrealsense` camera type.

Activate every shell:

```bash
cd ~/Documents/Github/lerobot
source scripts/jetson/activate_lerobot.sh
```

Optional Hub login (only for upload):

```bash
hf auth login
```

---

## 5. Verify installation

```bash
source scripts/jetson/activate_lerobot.sh

python -c "
import torch, lerobot
from lerobot.robots.so101_follower import SO101FollowerConfig
from lerobot.teleoperators.so101_leader import SO101LeaderConfig
print('lerobot', lerobot.__version__)
print('path', lerobot.__file__)
print('torch', torch.__version__, 'cuda', torch.cuda.is_available())
print('SO-101 configs OK')
"

lerobot-record --help | head -3
ls /dev/serial/by-id/
v4l2-ctl --list-devices    # RealSense → /dev/video0 ...
```

You should see `lerobot 0.4.0` and a path under `~/Documents/Github/lerobot/src/lerobot/`.

---

## 6. GPU training (optional)

```bash
source scripts/jetson/activate_lerobot.sh
bash scripts/jetson/build_pytorch_gpu.sh   # long one-time build
```

Or install a Jetson AI Lab prebuilt wheel (often faster — see script comments).

---

## 7. SO-101 hardware bring-up

Upstream assembly: [`docs/source/so101.mdx`](../source/so101.mdx).

### 7.1 Find ports

```bash
source scripts/jetson/activate_lerobot.sh
lerobot-find-port
ls -l /dev/serial/by-id/
```

**This lab mapping (use these every time):**

```text
Follower → /dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042535-if00
Leader   → /dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042348-if00
```

### 7.2 Motor ID setup (one-time)

```bash
lerobot-setup-motors \
  --robot.type=so101_follower \
  --robot.port=/dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042535-if00

lerobot-setup-motors \
  --teleop.type=so101_leader \
  --teleop.port=/dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042348-if00
```

### 7.3 Calibration (reuse same `id` everywhere)

```bash
lerobot-calibrate \
  --robot.type=so101_follower \
  --robot.port=/dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042535-if00 \
  --robot.id=sam_follower

lerobot-calibrate \
  --teleop.type=so101_leader \
  --teleop.port=/dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042348-if00 \
  --teleop.id=sam_leader
```

### 7.4 Practice teleop (no camera — smoothest)

```bash
lerobot-teleoperate \
  --robot.type=so101_follower \
  --robot.port=/dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042535-if00 \
  --robot.id=sam_follower \
  --teleop.type=so101_leader \
  --teleop.port=/dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042348-if00 \
  --teleop.id=sam_leader \
  --fps=60
```

### 7.5 Teleop with camera (optional check only)

Cameras in teleop wait for frames every tick and can make the follower lag. Prefer recording CLI for ACT data.

```bash
lerobot-teleoperate \
  --robot.type=so101_follower \
  --robot.port=/dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042535-if00 \
  --robot.id=sam_follower \
  --robot.cameras='{"front": {"type": "opencv", "index_or_path": 0, "width": 640, "height": 480, "fps": 30}}' \
  --teleop.type=so101_leader \
  --teleop.port=/dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042348-if00 \
  --teleop.id=sam_leader \
  --fps=30 \
  --display_data=false
```

---

## 8. Cameras on Jetson

### RealSense D435i via OpenCV (required on this machine)

```bash
v4l2-ctl --list-devices
```

Use RGB at `/dev/video0`:

```json
{"front": {"type": "opencv", "index_or_path": 0, "width": 640, "height": 480, "fps": 30}}
```

### Native `intelrealsense` / `pyrealsense2`

Not recommended on Jammy. PyPI wheels need newer GLIBC than this OS. Stick to OpenCV unless you build librealsense from source.

---

## 9. Record ACT demos (local, no Hub)

```bash
cd ~/Documents/Github/lerobot
source scripts/jetson/activate_lerobot.sh
mkdir -p datasets

lerobot-record \
  --robot.type=so101_follower \
  --robot.port=/dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042535-if00 \
  --robot.id=sam_follower \
  --robot.cameras='{"front": {"type": "opencv", "index_or_path": 0, "width": 640, "height": 480, "fps": 30}}' \
  --teleop.type=so101_leader \
  --teleop.port=/dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042348-if00 \
  --teleop.id=sam_leader \
  --dataset.repo_id=local/sam_so101_act \
  --dataset.root=$PWD/datasets/sam_so101_act \
  --dataset.single_task="Describe your task here" \
  --dataset.num_episodes=50 \
  --dataset.episode_time_s=30 \
  --dataset.reset_time_s=10 \
  --dataset.fps=30 \
  --dataset.push_to_hub=false \
  --display_data=false
```

**Keys (focus the terminal):**

| Key | Effect |
|-----|--------|
| **Right arrow** / `n` | End current phase early |
| **Left arrow** / `r` | Discard and re-record episode |
| **Esc** / `q` | Stop recording |

Do not Ctrl+C if you want the current episode saved.

**Confirm data was written:**

```bash
grep total_episodes datasets/sam_so101_act/meta/info.json
ls datasets/sam_so101_act/   # expect data/ meta/ videos/
```

`total_episodes` must be ≥ 1 before viz/replay.

---

## 10. Check recordings

### Visualize in Rerun (camera + joints)

```bash
source scripts/jetson/activate_lerobot.sh

lerobot-dataset-viz \
  --repo-id=local/sam_so101_act \
  --root=$PWD/datasets/sam_so101_act \
  --episode-index=0
```

### Replay on the follower arm

```bash
lerobot-replay \
  --robot.type=so101_follower \
  --robot.port=/dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042535-if00 \
  --robot.id=sam_follower \
  --dataset.repo_id=local/sam_so101_act \
  --dataset.root=$PWD/datasets/sam_so101_act \
  --dataset.episode=0
```

---

## 11. Train ACT

```bash
source scripts/jetson/activate_lerobot.sh

lerobot-train \
  --dataset.repo_id=local/sam_so101_act \
  --dataset.root=$PWD/datasets/sam_so101_act \
  --policy.type=act \
  --policy.device=cpu \
  --output_dir=outputs/train/act_so101_pick_place \
  --job_name=act_so101_pick_place \
  --batch_size=4 \
  --steps=50000 \
  --save_freq=10000 \
  --policy.push_to_hub=false
```

After GPU PyTorch (§6), switch `--policy.device=cuda` and raise `--batch_size` toward 8.

---

## 12. Evaluate on the robot

```bash
lerobot-record \
  --robot.type=so101_follower \
  --robot.port=/dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042535-if00 \
  --robot.id=sam_follower \
  --robot.cameras='{"front": {"type": "opencv", "index_or_path": 0, "width": 640, "height": 480, "fps": 30}}' \
  --dataset.repo_id=local/eval_sam_so101_act \
  --dataset.root=$PWD/datasets/eval_sam_so101_act \
  --dataset.single_task="Describe your task here" \
  --dataset.num_episodes=10 \
  --dataset.push_to_hub=false \
  --policy.path=outputs/train/act_so101_pick_place/checkpoints/last/pretrained_model
```

(Adjust `--policy.path` to your actual checkpoint folder.)

---

## 13. Troubleshooting

| Symptom | Fix |
|---------|-----|
| Viz/replay: empty / no episodes | Recording never finished `save_episode`; check `total_episodes` in `meta/info.json` |
| `libnvrtc.so.13` / torchcodec errors on viz | `activate_lerobot.sh` sets `LEROBOT_VIDEO_BACKEND=pyav` — re-source it |
| Follower lag with camera | Normal if cameras are in the control loop; use 30 FPS, `display_data=false`; practice teleop without cameras |
| `Permission denied` on tty | `dialout` group or `sudo chmod 666 /dev/ttyACM*` |
| Wrong arm moves | Confirm by-id mapping; ACM0/ACM1 can swap after reboot |
| `pyrealsense2` / GLIBC_2.38 | Use OpenCV `index_or_path: 0` |
| Import / wrong Python | `source scripts/jetson/activate_lerobot.sh` (clears ROS `PYTHONPATH`) |
| Wrong LeRobot version | `pip install -e ".[feetech]"` from this repo; verify `lerobot.__version__ == 0.4.0` |
| Feetech timeout | Motor LEDs, wiring, PSU voltage |
| Power throttling while training | `sudo nvpmodel -m 0` |

---

## 14. Daily checklist

See [`DAILY_START.md`](DAILY_START.md) for git + shell startup. Short version:

```bash
cd ~/Documents/Github/lerobot
git checkout jetson-so101
source scripts/jetson/activate_lerobot.sh
```

---

## 15. Platform files

| Path | Purpose |
|------|---------|
| `docs/setup/DAILY_START.md` | **Start here** — daily git + activate |
| `docs/setup/JETSON_ORIN_SO101.md` | This guide |
| `docs/setup/SAM_SO101_COMMANDS.md` | Copy-paste commands for this lab |
| `scripts/jetson/activate_lerobot.sh` | Env activation |
| `scripts/jetson/build_pytorch_gpu.sh` | Optional GPU PyTorch build |
| `datasets/` | Local recordings (gitignored) |

---

*Last updated: 2026-07-12 — single working tree at LeRobot v0.4.0 for Jetson Orin SO-101.*
