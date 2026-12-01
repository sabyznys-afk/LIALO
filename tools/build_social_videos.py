#!/usr/bin/env python3
"""Batch-encode Godot PNG frame sequences into social-ready MP4s and optional GIFs."""

from __future__ import annotations

import argparse
import shutil
import subprocess
import sys
from pathlib import Path

ASPECT_DIMENSIONS: dict[str, tuple[int, int]] = {
    "9:16": (1080, 1920),
    "16:9": (1920, 1080),
}


def parse_args(argv: list[str] | None = None) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Batch-encode LIALO PNG frame sequences into H.264 MP4 and optional palette-optimized GIFs."
    )
    parser.add_argument(
        "--input",
        type=Path,
        default=Path("output/social_clips"),
        help="Input directory containing clip subdirectories of PNG frames (default: output/social_clips)",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=Path("output/social_videos"),
        help="Output directory for encoded MP4/GIF files (default: output/social_videos)",
    )
    parser.add_argument(
        "--aspect",
        choices=["9:16", "16:9", "all"],
        default="all",
        help="Target aspect ratio filter/scale (default: all)",
    )
    parser.add_argument(
        "--fps",
        type=int,
        default=30,
        help="Output frame rate (default: 30)",
    )
    parser.add_argument(
        "--gif",
        action="store_true",
        help="Also generate palette-optimized GIFs alongside MP4 files",
    )
    return parser.parse_args(argv)


def discover_clip_dirs(input_root: Path, aspect_filter: str) -> list[tuple[Path, str]]:
    """Return list of (clip_dir, output_stem) pairs containing frame_*.png or *.png."""
    if not input_root.exists():
        return []

    clips: list[tuple[Path, str]] = []
    allowed_tags = None
    if aspect_filter != "all":
        allowed_tags = {aspect_filter.replace(":", "x")}

    for candidate in sorted(input_root.rglob("*")):
        if not candidate.is_dir():
            continue
        pngs = sorted(candidate.glob("frame_*.png")) or sorted(candidate.glob("*.png"))
        if not pngs:
            continue
        rel = candidate.relative_to(input_root)
        parts = rel.parts
        if allowed_tags and parts and parts[0] in ("9x16", "16x9") and parts[0] not in allowed_tags:
            continue
        stem = "_".join(parts) if parts else candidate.name
        clips.append((candidate, stem))
    return clips


def build_scale_filter(aspect: str, width_override: int | None = None) -> str:
    if aspect in ASPECT_DIMENSIONS:
        w, h = ASPECT_DIMENSIONS[aspect]
        return (
            f"scale={w}:{h}:force_original_aspect_ratio=decrease,"
            f"pad={w}:{h}:(ow-iw)/2:(oh-ih)/2:color=black"
        )
    if width_override:
        return f"scale={width_override}:-1:flags=lanczos"
    return "null"


def infer_aspect_for_clip(clip_dir: Path, aspect_arg: str) -> str:
    if aspect_arg != "all":
        return aspect_arg
    for part in clip_dir.parts:
        if part == "9x16":
            return "9:16"
        if part == "16x9":
            return "16:9"
    return "16:9"


def encode_clip(
    ffmpeg_bin: str,
    clip_dir: Path,
    out_dir: Path,
    stem: str,
    aspect: str,
    fps: int,
    make_gif: bool,
) -> None:
    has_numbered = any(clip_dir.glob("frame_*.png"))
    input_pattern = str(clip_dir / ("frame_%04d.png" if has_numbered else "*.png"))
    vf_scale = build_scale_filter(aspect)

    mp4_path = out_dir / f"{stem}.mp4"
    mp4_cmd = [
        ffmpeg_bin,
        "-y",
        "-framerate",
        str(fps),
    ]
    if not has_numbered:
        mp4_cmd.extend(["-pattern_type", "glob"])
    mp4_cmd.extend([
        "-i",
        input_pattern,
        "-vf",
        vf_scale,
        "-c:v",
        "libx264",
        "-pix_fmt",
        "yuv420p",
        "-movflags",
        "+faststart",
        str(mp4_path),
    ])
    subprocess.run(mp4_cmd, check=True)
    print(f"[build_social_videos] Wrote {mp4_path}")

    if make_gif:
        palette_path = out_dir / f"{stem}_palette.png"
        gif_path = out_dir / f"{stem}.gif"
        gif_w = 540 if aspect == "9:16" else 720
        gif_scale = f"fps={min(fps, 24)},scale={gif_w}:-1:flags=lanczos"

        palette_cmd = [
            ffmpeg_bin,
            "-y",
            "-framerate",
            str(fps),
        ]
        if not has_numbered:
            palette_cmd.extend(["-pattern_type", "glob"])
        palette_cmd.extend([
            "-i",
            input_pattern,
            "-vf",
            f"{gif_scale},palettegen=stats_mode=diff",
            str(palette_path),
        ])
        subprocess.run(palette_cmd, check=True)

        gif_cmd = [
            ffmpeg_bin,
            "-y",
            "-framerate",
            str(fps),
        ]
        if not has_numbered:
            gif_cmd.extend(["-pattern_type", "glob"])
        gif_cmd.extend([
            "-i",
            input_pattern,
            "-i",
            str(palette_path),
            "-lavfi",
            f"{gif_scale} [x]; [x][1:v] paletteuse=dither=bayer:bayer_scale=3",
            str(gif_path),
        ])
        subprocess.run(gif_cmd, check=True)
        palette_path.unlink(missing_ok=True)
        print(f"[build_social_videos] Wrote {gif_path}")


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv)
    ffmpeg_bin = shutil.which("ffmpeg")
    if not ffmpeg_bin:
        print(
            "[build_social_videos] Error: 'ffmpeg' not found on PATH. Install FFmpeg and retry.",
            file=sys.stderr,
        )
        return 1

    clips = discover_clip_dirs(args.input, args.aspect)
    if not clips:
        print(f"[build_social_videos] No PNG clip directories found under: {args.input}")
        return 0

    args.output.mkdir(parents=True, exist_ok=True)
    for clip_dir, stem in clips:
        aspect = infer_aspect_for_clip(clip_dir, args.aspect)
        encode_clip(ffmpeg_bin, clip_dir, args.output, stem, aspect, args.fps, args.gif)

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
