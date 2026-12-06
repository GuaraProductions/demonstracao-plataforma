"""Records the gameplay clips with Godot's Movie Maker and converts them to MP4.

Usage (from the project folder):
    python tools/clips/record.py                 # every clip
    python tools/clips/record.py bala parallax   # some clips
    python tools/clips/record.py --out <folder>  # output folder

Clips that show collision shapes run with --debug-collisions.
Output: <out>/<clip>.mp4 (H.264, 1920x1080, 30 fps, no audio).
"""
import argparse
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[2]
DEFAULT_OUT = PROJECT.parent / "remotion-anim" / "public" / "assets" / "nodes-2d" / "clipes"
DEBUG_COLLISIONS = {"caixa-briga", "inimigo-raio"}


def clip_names() -> list[str]:
    text = (PROJECT / "tools" / "clips" / "director.gd").read_text(encoding="utf-8")
    return re.findall(r'^\t"([a-z0-9-]+)": \{', text, flags=re.M)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("clips", nargs="*")
    parser.add_argument("--out", type=Path, default=DEFAULT_OUT)
    args = parser.parse_args()
    godot = os.environ.get("GODOT4_BIN")
    ffmpeg = shutil.which("ffmpeg")
    if not godot or not ffmpeg:
        print("GODOT4_BIN or ffmpeg not found", file=sys.stderr)
        return 1
    names = args.clips or clip_names()
    args.out.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        for name in names:
            avi = Path(tmp) / f"{name}.avi"
            cmd = [godot, "--path", str(PROJECT), "--write-movie", str(avi), "--fixed-fps", "30",
                   "--resolution", "1920x1080", "--windowed", "--disable-vsync"]
            if name in DEBUG_COLLISIONS:
                cmd.append("--debug-collisions")
            cmd += ["res://tools/clips/director.tscn", "--", f"--clip={name}"]
            run = subprocess.run(cmd, capture_output=True, text=True, timeout=180)
            errors = [l for l in (run.stdout + run.stderr).splitlines() if "ERROR" in l or "SCRIPT" in l]
            if not avi.exists():
                print(f"{name}: no video (exit {run.returncode})\n" + "\n".join(errors))
                continue
            mp4 = args.out / f"{name}.mp4"
            subprocess.run([ffmpeg, "-y", "-loglevel", "error", "-i", str(avi), "-an", "-c:v", "libx264",
                            "-crf", "16", "-preset", "slow", "-pix_fmt", "yuv420p", "-r", "30", str(mp4)], check=True)
            print(f"{name}: {mp4}" + ("\n  " + "\n  ".join(errors) if errors else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main())
