# SAM SO-101 — copy-paste commands (Jetson Orin)

Always start with:

```bash
cd ~/Documents/Github/lerobot
source scripts/jetson/activate_lerobot.sh
```

## Ports and IDs

| Role | Port | ID |
|------|------|-----|
| Follower | `/dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042535-if00` | `sam_follower` |
| Leader | `/dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042348-if00` | `sam_leader` |
| Camera | OpenCV `/dev/video0` (RealSense RGB) | `front` |

---

## Practice teleop (smooth — no camera)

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

---

## Record ACT dataset (local)

```bash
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

**Keys:** Right arrow = end early · Left arrow = re-record · Esc = stop  
**Do not Ctrl+C** if you want the episode saved.

Short smoke test (1 episode, 20 s):

```bash
lerobot-record \
  --robot.type=so101_follower \
  --robot.port=/dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042535-if00 \
  --robot.id=sam_follower \
  --robot.cameras='{"front": {"type": "opencv", "index_or_path": 0, "width": 640, "height": 480, "fps": 30}}' \
  --teleop.type=so101_leader \
  --teleop.port=/dev/serial/by-id/usb-1a86_USB_Single_Serial_5B3D042348-if00 \
  --teleop.id=sam_leader \
  --dataset.repo_id=local/sam_so101_act_test \
  --dataset.root=$PWD/datasets/sam_so101_act_test \
  --dataset.single_task="Test pick task" \
  --dataset.num_episodes=1 \
  --dataset.episode_time_s=20 \
  --dataset.reset_time_s=5 \
  --dataset.fps=30 \
  --dataset.push_to_hub=false \
  --display_data=false
```

Confirm:

```bash
grep total_episodes datasets/sam_so101_act_test/meta/info.json
# need total_episodes >= 1
```

---

## Visualize episode

(`activate_lerobot.sh` sets `LEROBOT_VIDEO_BACKEND=pyav` so Jetson can decode videos.)

```bash
lerobot-dataset-viz \
  --repo-id=local/sam_so101_act \
  --root=$PWD/datasets/sam_so101_act \
  --episode-index=0
```

Old successful recording from previous repo:

```bash
lerobot-dataset-viz \
  --repo-id=local/sam_so101_act \
  --root=/home/profziad-orin-64gb-devkit/Documents/Github/lerobot_mine/datasets/sam_so101_act_test \
  --episode-index=0
```

---

## Replay on follower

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

## Recalibrate (only if needed)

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
