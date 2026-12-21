#!/usr/bin/env python3
"""LIALO Reels Studio helper CLI (VIDEO ENGINE · V4).

Provides deterministic local tooling for short-form video production:
  - doctor:       verify HyperFrames, FFmpeg, FFprobe, Whisper, Edge TTS, Chrome
  - voices:       list available Edge TTS voices (filtered by locale prefix)
  - tts:          synthesize voiceover audio with Edge TTS
  - transcribe:   transcribe audio/video with Whisper word-level timestamps
  - analyze-refs: inspect reference reels in `style reference/` (probe, scene cuts,
                  EBU R128 loudness, contact sheet, Whisper transcript/pacing)
"""

from __future__ import annotations

import argparse
import asyncio
import json
import os
import re
import shutil
import subprocess
import sys
from pathlib import Path
from typing import Any

STUDIO_ROOT = Path(__file__).resolve().parent.parent
REF_DIR = STUDIO_ROOT / "style reference"
RAW_DIR = STUDIO_ROOT / "raw videos"
EXPORT_DIR = STUDIO_ROOT / "export"
WORK_DIR = STUDIO_ROOT / "work"
REF_ANALYSIS_DIR = WORK_DIR / "ref_analysis"

VIDEO_EXTS = {".mp4", ".mov", ".mkv", ".webm", ".m4v"}
CHROME_CANDIDATES = [
    Path(r"C:\Program Files\Google\Chrome\Application\chrome.exe"),
    Path(r"C:\Program Files (x86)\Google\Chrome\Application\chrome.exe"),
]


def _extra_bin_dirs() -> list[Path]:
    dirs: list[Path] = []
    local_app = os.environ.get("LOCALAPPDATA")
    if local_app:
        winget_links = Path(local_app) / "Microsoft" / "WinGet" / "Links"
        if winget_links.is_dir():
            dirs.append(winget_links)
        winget_pkgs = Path(local_app) / "Microsoft" / "WinGet" / "Packages"
        if winget_pkgs.is_dir():
            for p in winget_pkgs.glob("Gyan.FFmpeg*/*/bin"):
                if p.is_dir():
                    dirs.append(p)
            for p in winget_pkgs.glob("Gyan.FFmpeg*/**/bin"):
                if p.is_dir() and p not in dirs:
                    dirs.append(p)
    venv_scripts = STUDIO_ROOT / ".venv" / "Scripts"
    if venv_scripts.is_dir():
        dirs.insert(0, venv_scripts)
    return dirs


def _find_tool(name: str) -> str | None:
    found = shutil.which(name)
    if found:
        return found
    for d in _extra_bin_dirs():
        for ext in ("", ".exe", ".cmd", ".bat"):
            cand = d / f"{name}{ext}"
            if cand.is_file():
                return str(cand)
    return None


def _ensure_ffmpeg_on_path() -> None:
    for tool in ("ffmpeg", "ffprobe"):
        path = _find_tool(tool)
        if path:
            parent = str(Path(path).parent)
            if parent.lower() not in os.environ.get("PATH", "").lower():
                os.environ["PATH"] = parent + os.pathsep + os.environ.get("PATH", "")


def _run(cmd: list[str], timeout: int = 120) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        cmd,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        timeout=timeout,
        shell=(os.name == "nt" and cmd[0].lower().endswith((".cmd", ".bat", ".ps1"))),
    )


def _format_srt_time(seconds: float) -> str:
    ms_total = max(0, int(round(seconds * 1000)))
    hrs, rem = divmod(ms_total, 3_600_000)
    mins, rem = divmod(rem, 60_000)
    secs, ms = divmod(rem, 1000)
    return f"{hrs:02d}:{mins:02d}:{secs:02d},{ms:03d}"


def cmd_doctor(_args: argparse.Namespace) -> int:
    _ensure_ffmpeg_on_path()
    checks: list[tuple[str, bool, str]] = []

    hf = _find_tool("hyperframes")
    if hf:
        r = _run([hf, "--version"], timeout=30)
        ver = (r.stdout or r.stderr).strip().splitlines()[0] if (r.stdout or r.stderr).strip() else "unknown"
        checks.append(("hyperframes", r.returncode == 0, f"{ver} ({hf})"))
    else:
        checks.append(("hyperframes", False, "NOT FOUND — run: npm install -g hyperframes"))

    for bin_name in ("ffmpeg", "ffprobe"):
        p = _find_tool(bin_name)
        if p:
            r = _run([p, "-version"], timeout=20)
            ver = (r.stdout or r.stderr).strip().splitlines()[0] if (r.stdout or r.stderr).strip() else "unknown"
            checks.append((bin_name, r.returncode == 0, f"{ver} ({p})"))
        else:
            checks.append((bin_name, False, "NOT FOUND — run: winget install Gyan.FFmpeg"))

    try:
        import whisper  # type: ignore

        ver = getattr(whisper, "__version__", "installed")
        checks.append(("whisper", True, f"openai-whisper {ver} ({sys.executable})"))
    except Exception as exc:
        checks.append(("whisper", False, f"IMPORT ERROR: {exc}"))

    try:
        import edge_tts  # type: ignore

        ver = getattr(edge_tts, "__version__", "installed")
        checks.append(("edge-tts", True, f"edge-tts {ver} ({sys.executable})"))
    except Exception as exc:
        checks.append(("edge-tts", False, f"IMPORT ERROR: {exc}"))

    chrome = next((str(p) for p in CHROME_CANDIDATES if p.is_file()), _find_tool("chrome"))
    if chrome:
        checks.append(("chrome", True, chrome))
    else:
        checks.append(("chrome", False, "NOT FOUND — install Google Chrome for HyperFrames rendering"))

    all_ok = True
    for name, ok, detail in checks:
        status = "OK" if ok else "FAIL"
        print(f"[{status:4s}] {name:12s}: {detail}")
        if not ok:
            all_ok = False
    return 0 if all_ok else 1


def cmd_voices(args: argparse.Namespace) -> int:
    import edge_tts  # type: ignore

    async def _list() -> list[dict[str, Any]]:
        voices = await edge_tts.list_voices()
        if args.lang:
            pref = args.lang.lower()
            voices = [v for v in voices if v.get("Locale", "").lower().startswith(pref)]
        return voices

    voices = asyncio.run(_list())
    for v in voices:
        print(f"{v.get('ShortName', ''):32s} {v.get('Gender', ''):8s} {v.get('Locale', '')}")
    print(f"Total: {len(voices)}")
    return 0


def cmd_tts(args: argparse.Namespace) -> int:
    import edge_tts  # type: ignore

    if args.text_file:
        text = Path(args.text_file).read_text(encoding="utf-8").strip()
    elif args.text:
        text = args.text.strip()
    else:
        print("ERROR: Provide --text or --text-file", file=sys.stderr)
        return 2

    if not text:
        print("ERROR: Empty TTS text", file=sys.stderr)
        return 2

    out_path = Path(args.out).resolve()
    out_path.parent.mkdir(parents=True, exist_ok=True)

    async def _synth() -> None:
        comm = edge_tts.Communicate(text=text, voice=args.voice, rate=args.rate, pitch=args.pitch)
        await comm.save(str(out_path))

    asyncio.run(_synth())
    size = out_path.stat().st_size if out_path.is_file() else 0
    print(f"TTS_OK: {out_path} ({size} bytes, voice={args.voice})")
    return 0 if size > 0 else 1


def _transcribe_file(audio_path: Path, model_name: str, language: str | None) -> dict[str, Any]:
    _ensure_ffmpeg_on_path()
    import whisper  # type: ignore

    model = whisper.load_model(model_name)
    kwargs: dict[str, Any] = {"word_timestamps": True, "fp16": False, "verbose": False}
    if language:
        kwargs["language"] = language
    result = model.transcribe(str(audio_path), **kwargs)

    words: list[dict[str, Any]] = []
    segments: list[dict[str, Any]] = []
    for seg in result.get("segments", []):
        seg_entry: dict[str, Any] = {
            "id": seg.get("id"),
            "start": round(float(seg.get("start", 0.0)), 3),
            "end": round(float(seg.get("end", 0.0)), 3),
            "text": str(seg.get("text", "")).strip(),
        }
        seg_words: list[dict[str, Any]] = []
        for w in seg.get("words", []) or []:
            we = {
                "word": str(w.get("word", "")).strip(),
                "start": round(float(w.get("start", 0.0)), 3),
                "end": round(float(w.get("end", 0.0)), 3),
                "probability": round(float(w.get("probability", 0.0)), 3),
            }
            if we["word"]:
                seg_words.append(we)
                words.append(we)
        seg_entry["words"] = seg_words
        segments.append(seg_entry)

    return {
        "source": str(audio_path),
        "model": model_name,
        "language": result.get("language"),
        "text": str(result.get("text", "")).strip(),
        "word_count": len(words),
        "words": words,
        "segments": segments,
    }


def _write_srt(data: dict[str, Any], out_srt: Path) -> None:
    lines: list[str] = []
    for idx, seg in enumerate(data.get("segments", []), start=1):
        lines.append(str(idx))
        lines.append(f"{_format_srt_time(seg['start'])} --> {_format_srt_time(seg['end'])}")
        lines.append(seg["text"])
        lines.append("")
    out_srt.write_text("\n".join(lines), encoding="utf-8")


def cmd_transcribe(args: argparse.Namespace) -> int:
    src = Path(args.input).resolve()
    if not src.is_file():
        print(f"ERROR: Input not found: {src}", file=sys.stderr)
        return 2

    out_dir = Path(args.out_dir).resolve() if args.out_dir else src.parent
    out_dir.mkdir(parents=True, exist_ok=True)
    data = _transcribe_file(src, args.model, args.language)

    json_path = out_dir / "transcript.json"
    srt_path = out_dir / "captions.srt"
    json_path.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    _write_srt(data, srt_path)
    print(f"TRANSCRIBE_OK: {json_path} ({data['word_count']} words, lang={data['language']})")
    print(f"SRT_OK:        {srt_path}")
    return 0


def _probe_video(ffprobe: str, path: Path) -> dict[str, Any]:
    r = _run(
        [
            ffprobe,
            "-v",
            "error",
            "-print_format",
            "json",
            "-show_format",
            "-show_streams",
            str(path),
        ],
        timeout=30,
    )
    raw = json.loads(r.stdout) if r.returncode == 0 and r.stdout.strip() else {}
    v_stream = next((s for s in raw.get("streams", []) if s.get("codec_type") == "video"), {})
    a_stream = next((s for s in raw.get("streams", []) if s.get("codec_type") == "audio"), {})
    fmt = raw.get("format", {})
    fps_raw = v_stream.get("r_frame_rate", "0/1")
    num, den = (fps_raw.split("/") + ["1"])[:2]
    fps = round(float(num) / max(1.0, float(den)), 2)
    return {
        "duration_s": round(float(fmt.get("duration", 0.0)), 2),
        "width": v_stream.get("width"),
        "height": v_stream.get("height"),
        "fps": fps,
        "video_codec": v_stream.get("codec_name"),
        "audio_codec": a_stream.get("codec_name"),
        "has_audio": bool(a_stream),
        "bit_rate": int(fmt.get("bit_rate", 0) or 0),
    }


def _detect_scene_cuts(ffmpeg: str, path: Path, threshold: float = 0.32) -> list[float]:
    r = _run(
        [
            ffmpeg,
            "-hide_banner",
            "-i",
            str(path),
            "-vf",
            f"select='gt(scene,{threshold})',showinfo",
            "-f",
            "null",
            "-",
        ],
        timeout=120,
    )
    cuts = [round(float(m), 3) for m in re.findall(r"pts_time:([0-9.]+)", r.stderr or "")]
    return cuts


def _measure_loudness(ffmpeg: str, path: Path) -> dict[str, Any]:
    r = _run(
        [
            ffmpeg,
            "-hide_banner",
            "-i",
            str(path),
            "-af",
            "ebur128=framelog=verbose",
            "-f",
            "null",
            "-",
        ],
        timeout=120,
    )
    stderr = r.stderr or ""
    m_i = re.search(r"I:\s*(-?[0-9.]+)\s*LUFS", stderr)
    m_lra = re.search(r"LRA:\s*(-?[0-9.]+)\s*LU", stderr)
    m_tp = re.search(r"Peak:\s*(-?[0-9.]+)\s*dBFS", stderr)
    return {
        "integrated_lufs": float(m_i.group(1)) if m_i else None,
        "loudness_range_lu": float(m_lra.group(1)) if m_lra else None,
        "true_peak_dbfs": float(m_tp.group(1)) if m_tp else None,
    }


def _make_contact_sheet(ffmpeg: str, path: Path, out_png: Path, duration_s: float) -> bool:
    fps_val = max(0.08, min(1.0, 9.0 / max(1.0, duration_s)))
    r = _run(
        [
            ffmpeg,
            "-y",
            "-hide_banner",
            "-i",
            str(path),
            "-vf",
            f"fps={fps_val:.4f},scale=320:-2,tile=3x3",
            "-frames:v",
            "1",
            str(out_png),
        ],
        timeout=120,
    )
    return r.returncode == 0 and out_png.is_file()


def cmd_analyze_refs(args: argparse.Namespace) -> int:
    _ensure_ffmpeg_on_path()
    ffmpeg = _find_tool("ffmpeg")
    ffprobe = _find_tool("ffprobe")
    if not ffmpeg or not ffprobe:
        print("ERROR: ffmpeg/ffprobe not found. Run doctor first.", file=sys.stderr)
        return 1

    ref_dir = Path(args.ref_dir).resolve()
    out_dir = Path(args.out_dir).resolve()
    out_dir.mkdir(parents=True, exist_ok=True)

    videos = sorted(p for p in ref_dir.iterdir() if p.is_file() and p.suffix.lower() in VIDEO_EXTS) if ref_dir.is_dir() else []
    if not videos:
        print(f"NO_REFS: Drop 2-3 viral reference reels into {ref_dir}")
        return 0

    summary: list[dict[str, Any]] = []
    for vid in videos:
        slug = re.sub(r"[^a-zA-Z0-9_-]+", "_", vid.stem).strip("_") or "ref"
        probe = _probe_video(ffprobe, vid)
        cuts = _detect_scene_cuts(ffmpeg, vid, args.scene_threshold)
        loudness = _measure_loudness(ffmpeg, vid) if probe.get("has_audio") else {}
        sheet_png = out_dir / f"{slug}_contact_sheet.png"
        sheet_ok = _make_contact_sheet(ffmpeg, vid, sheet_png, max(1.0, float(probe["duration_s"])))

        dur = max(0.1, float(probe["duration_s"]))
        avg_shot_s = round(dur / max(1, len(cuts) + 1), 2)
        entry: dict[str, Any] = {
            "file": str(vid),
            "slug": slug,
            "probe": probe,
            "scene_cut_count": len(cuts),
            "avg_shot_seconds": avg_shot_s,
            "scene_cuts_s": cuts,
            "loudness": loudness,
            "contact_sheet": str(sheet_png) if sheet_ok else None,
        }

        if not args.skip_whisper and probe.get("has_audio"):
            tx = _transcribe_file(vid, args.model, args.language)
            tx_path = out_dir / f"{slug}_transcript.json"
            tx_path.write_text(json.dumps(tx, ensure_ascii=False, indent=2), encoding="utf-8")
            entry["transcript_json"] = str(tx_path)
            entry["language"] = tx.get("language")
            entry["word_count"] = tx.get("word_count", 0)
            entry["words_per_minute"] = round(tx.get("word_count", 0) / (dur / 60.0), 1)
            entry["hook_first_12_words"] = " ".join(w["word"] for w in tx.get("words", [])[:12])

        summary.append(entry)
        print(f"ANALYZED: {vid.name} | {probe['width']}x{probe['height']} {probe['duration_s']}s | cuts={len(cuts)} (avg {avg_shot_s}s/shot)")

    summary_path = out_dir / "summary.json"
    summary_path.write_text(json.dumps({"references": summary}, ensure_ascii=False, indent=2), encoding="utf-8")
    print(f"SUMMARY_OK: {summary_path}")
    return 0


def build_parser() -> argparse.ArgumentParser:
    p = argparse.ArgumentParser(description="LIALO Reels Studio helper CLI")
    sub = p.add_subparsers(dest="command", required=True)

    sp_doc = sub.add_parser("doctor", help="Check all required video studio tools")
    sp_doc.set_defaults(func=cmd_doctor)

    sp_v = sub.add_parser("voices", help="List available Edge TTS voices")
    sp_v.add_argument("--lang", default=None, help="Filter by locale prefix, e.g. cs or en")
    sp_v.set_defaults(func=cmd_voices)

    sp_tts = sub.add_parser("tts", help="Generate narration MP3 via Edge TTS")
    sp_tts.add_argument("--text", default=None)
    sp_tts.add_argument("--text-file", default=None)
    sp_tts.add_argument("--voice", default="cs-CZ-AntoninNeural")
    sp_tts.add_argument("--rate", default="+0%")
    sp_tts.add_argument("--pitch", default="+0Hz")
    sp_tts.add_argument("--out", required=True)
    sp_tts.set_defaults(func=cmd_tts)

    sp_tx = sub.add_parser("transcribe", help="Transcribe audio/video with Whisper word timestamps")
    sp_tx.add_argument("--input", required=True)
    sp_tx.add_argument("--out-dir", default=None)
    sp_tx.add_argument("--model", default="base")
    sp_tx.add_argument("--language", default=None)
    sp_tx.set_defaults(func=cmd_transcribe)

    sp_ref = sub.add_parser("analyze-refs", help="Analyze viral reference reels in style reference/")
    sp_ref.add_argument("--ref-dir", default=str(REF_DIR))
    sp_ref.add_argument("--out-dir", default=str(REF_ANALYSIS_DIR))
    sp_ref.add_argument("--model", default="base")
    sp_ref.add_argument("--language", default=None)
    sp_ref.add_argument("--scene-threshold", type=float, default=0.32)
    sp_ref.add_argument("--skip-whisper", action="store_true")
    sp_ref.set_defaults(func=cmd_analyze_refs)

    return p


def main() -> int:
    parser = build_parser()
    args = parser.parse_args()
    return args.func(args)


if __name__ == "__main__":
    raise SystemExit(main())
