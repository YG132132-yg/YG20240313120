#!/usr/bin/env python3
"""通过 hdc 自动操作模拟器并生成剧情应用演示视频。

说明：模拟器没有可用的系统录屏命令，因此按约 1 秒/帧截取真实屏幕，
再编码为 MP4；点击坐标基于 1260x2720 分辨率。
"""
from __future__ import annotations

import json
import shutil
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FRAMES_DIR = ROOT / "docs" / "video" / "frames"
OUTPUT = ROOT / "docs" / "video" / "story-decision-demo.mp4"
MANIFEST = ROOT / "docs" / "video" / "record-manifest.json"
BUNDLE = "com.example.storydecision"
ABILITY = "EntryAbility"
HDC = r"D:\DevEco\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe"
REMOTE_FRAME = "/data/local/tmp/story_demo_frame.jpeg"

# (动作发生的相对秒数, 动作名, hdc 命令参数)
ACTIONS: list[tuple[float, str, list[str]]] = [
    (4.0, "继续上次冒险", ["shell", "uitest", "uiInput", "click", "630", "1130"]),
    (9.0, "选择剧情分支", ["shell", "uitest", "uiInput", "click", "630", "1905"]),
    (14.0, "进入存档管理", ["shell", "uitest", "uiInput", "click", "1135", "205"]),
    (18.0, "保存到手动槽1", ["shell", "uitest", "uiInput", "click", "270", "1465"]),
    (23.0, "返回剧情页", ["shell", "uitest", "uiInput", "click", "1135", "205"]),
    (28.0, "强制停止应用", ["shell", "aa", "force-stop", BUNDLE]),
    (31.0, "重新启动应用", ["shell", "aa", "start", "-a", ABILITY, "-b", BUNDLE]),
    (36.0, "继续上次冒险", ["shell", "uitest", "uiInput", "click", "630", "1130"]),
    (41.0, "再次停止应用返回首页", ["shell", "aa", "force-stop", BUNDLE]),
    (44.0, "重新启动应用", ["shell", "aa", "start", "-a", ABILITY, "-b", BUNDLE]),
    (48.0, "进入模块测试", ["shell", "uitest", "uiInput", "click", "930", "1510"]),
]
DURATION = 53.0


def run_hdc(args: list[str], check: bool = True) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [HDC, *args],
        check=check,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )


def capture_frame(index: int) -> Path:
    local = FRAMES_DIR / f"frame_{index:04d}.jpg"
    run_hdc(["shell", "snapshot_display", "-f", REMOTE_FRAME])
    run_hdc(["file", "recv", REMOTE_FRAME, str(local)])
    if not local.exists() or local.stat().st_size < 1024:
        raise RuntimeError(f"截图失败: {local}")
    return local


def encode_video() -> None:
    try:
        import imageio_ffmpeg
    except ImportError:
        sys.path.insert(0, r"D:\HarmonyProjects\tools\pylibs")
        import imageio_ffmpeg

    ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
    cmd = [
        ffmpeg, "-y",
        "-framerate", "1",
        "-i", str(FRAMES_DIR / "frame_%04d.jpg"),
        "-c:v", "libx264",
        "-preset", "medium",
        "-crf", "23",
        "-pix_fmt", "yuv420p",
        "-movflags", "+faststart",
        str(OUTPUT),
    ]
    result = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if result.returncode != 0:
        print(result.stdout)
        print(result.stderr, file=sys.stderr)
        raise RuntimeError("FFmpeg 编码失败")


def main() -> int:
    if not Path(HDC).exists():
        raise FileNotFoundError(HDC)
    if FRAMES_DIR.exists():
        shutil.rmtree(FRAMES_DIR)
    FRAMES_DIR.mkdir(parents=True, exist_ok=True)

    targets = run_hdc(["list", "targets"])
    if "Empty" in targets.stdout or not targets.stdout.strip():
        raise RuntimeError("没有可用的 HarmonyOS 设备或模拟器")

    manifest = {"duration": DURATION, "fps": 1, "actions": [], "frames": []}
    run_hdc(["shell", "aa", "force-stop", BUNDLE])
    run_hdc(["shell", "aa", "start", "-a", ABILITY, "-b", BUNDLE])
    time.sleep(4)

    start = time.monotonic()
    next_capture = 0.0
    action_index = 0
    frame_index = 0

    while time.monotonic() - start < DURATION:
        now = time.monotonic() - start
        while action_index < len(ACTIONS) and now >= ACTIONS[action_index][0]:
            at, name, args = ACTIONS[action_index]
            proc = run_hdc(args, check=False)
            manifest["actions"].append({
                "at": round(at, 2),
                "name": name,
                "command": args,
                "returncode": proc.returncode,
                "output": (proc.stdout + proc.stderr).strip()[-300:],
            })
            print(f"[{at:5.1f}s] {name}: rc={proc.returncode}")
            action_index += 1

        if now >= next_capture:
            frame = capture_frame(frame_index)
            manifest["frames"].append({"index": frame_index, "file": frame.name})
            frame_index += 1
            next_capture += 1.0

        time.sleep(0.08)

    MANIFEST.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"captured={frame_index}")
    encode_video()
    print(f"VIDEO_OK {OUTPUT} ({OUTPUT.stat().st_size} bytes)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
