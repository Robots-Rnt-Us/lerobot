# Daily start — Jetson Orin + LeRobot v0.4.0

**One repo, one branch:** `~/Documents/Github/lerobot` on `jetson-so101` (not `main`).

---

## Every time you open a terminal

Copy-paste this block:

```bash
cd ~/Documents/Github/lerobot
git checkout jetson-so101
source scripts/jetson/activate_lerobot.sh
```

You should see something like:

```text
LeRobot 0.4.0 | Python 3.12.x | torch 2.7.x+cpu | CUDA False | video pyav
```

Then use robot commands from [`SAM_SO101_COMMANDS.md`](SAM_SO101_COMMANDS.md) (teleop, record, viz, replay, train).

---

## Git cheat sheet (3 commands)

You only need these on a normal day. **Do not merge into `main`.** Stay on `jetson-so101`.

| When | Command | What it does |
|------|---------|--------------|
| **Start of day** (optional) | `git status` | Shows your branch and any uncommitted changes |
| **After editing code/docs** | `git add -A && git commit -m "your message"` | Saves a snapshot on `jetson-so101` |
| **Back up to GitHub** | `git push` | Uploads your commits to `robots-rnt-us/jetson-so101` |

### Pull — only when you changed something on another machine

```bash
git pull robots-rnt-us jetson-so101
```

Use this **only if** you pushed from another computer and want those changes here.  
If you only work on this Jetson, skip `git pull`.

**What `git pull` does:** downloads new commits from GitHub’s `jetson-so101` branch and merges them into your current local branch. It does **not** touch `main`.

---

## Quick reference

```bash
# 1. Daily shell setup (always)
cd ~/Documents/Github/lerobot
git checkout jetson-so101
source scripts/jetson/activate_lerobot.sh

# 2. See where you are (optional)
git status

# 3. Save your work (after edits)
git add -A
git commit -m "Describe what you changed"

# 4. Upload to GitHub (after commit)
git push

# 5. Get updates from GitHub (only if you edited elsewhere)
git pull robots-rnt-us jetson-so101
```

---

## Robot work (after activate)

| Task | Doc |
|------|-----|
| Teleop, record, viz, replay | [`SAM_SO101_COMMANDS.md`](SAM_SO101_COMMANDS.md) |
| Full install / troubleshooting | [`JETSON_ORIN_SO101.md`](JETSON_ORIN_SO101.md) |

**Datasets** live in `datasets/` (gitignored — not committed).  
**Calibrations** live in `~/.cache/huggingface/lerobot/calibration/`.

---

## Rules of thumb

1. **Branch:** always `jetson-so101` — never merge to `main` on this Jetson.
2. **Activate:** always `source scripts/jetson/activate_lerobot.sh` before `lerobot-*` commands.
3. **Recording:** `--display_data=false`, finish episodes with **Right arrow** (not Ctrl+C).
4. **Git:** `status` → `commit` → `push`. Pull only when you need changes from another machine.
