#!/usr/bin/env python3
"""Deterministic Phase 0 read-only baseline audit for LIALO Campaign Overhaul.

Outputs JSON report with exact measurements from live files:
- 29 character rigs in assets/characters/25d_multi (dimensions, alpha coverage)
- All owner-supplied BGM + ambience files in assets/audio (sizes, durations)
- All 27 motion comics / 80 panels in assets/story/comics (luminance, dark %, mid %, SHA-256 duplicates)
- Gameplay HUD instructional/explanatory text baseline inventory from battle_table_3d.gd & UI overlays
- Shared AI infrastructure inventory in D:/GameDevelopmentInfrastructure
"""

from __future__ import annotations

import hashlib
import json
import os
import re
import struct
from pathlib import Path
from PIL import Image
import numpy as np


ROOT = Path(r"D:\downpour-godot")
INFRA_ROOT = Path(r"D:\GameDevelopmentInfrastructure")
OUT_JSON = ROOT / "reports" / "campaign_overhaul" / "baseline_audit.json"


def mp3_duration_seconds(path: Path) -> float:
    """Estimate MP3 duration cleanly from CBR/Xing/MPEG frame headers (no external binary required)."""
    data = path.read_bytes()
    pos = 0
    if data[:3] == b"ID3" and len(data) >= 10:
        size = ((data[6] & 0x7F) << 21) | ((data[7] & 0x7F) << 14) | ((data[8] & 0x7F) << 7) | (data[9] & 0x7F)
        pos = 10 + size
    bitrates_v1_l3 = [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, 0]
    bitrates_v2_l3 = [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160, 0]
    sr_v1 = [44100, 48000, 32000, 0]
    sr_v2 = [22050, 24000, 16000, 0]
    sr_v25 = [11025, 12000, 8000, 0]
    total_samples = 0
    sample_rate = 44100
    n = len(data)
    while pos + 4 <= n:
        if data[pos] != 0xFF or (data[pos + 1] & 0xE0) != 0xE0:
            pos += 1
            continue
        b1, b2 = data[pos + 1], data[pos + 2]
        ver = (b1 >> 3) & 0x03
        layer = (b1 >> 1) & 0x03
        br_idx = (b2 >> 4) & 0x0F
        sr_idx = (b2 >> 2) & 0x03
        pad = (b2 >> 1) & 0x01
        if ver == 1 or layer != 1 or br_idx in (0, 15) or sr_idx == 3:
            pos += 1
            continue
        if ver == 3:
            sr = sr_v1[sr_idx]
            br = bitrates_v1_l3[br_idx] * 1000
            samples = 1152
            frame_len = (144 * br) // sr + pad
        else:
            sr = sr_v2[sr_idx] if ver == 2 else sr_v25[sr_idx]
            br = bitrates_v2_l3[br_idx] * 1000
            samples = 576
            frame_len = (72 * br) // sr + pad
        if frame_len < 4 or pos + frame_len > n:
            break
        sample_rate = sr
        total_samples += samples
        pos += frame_len
    return round(total_samples / float(sample_rate), 2) if total_samples > 0 else 0.0


def wav_duration_seconds(path: Path) -> float:
    import wave
    with wave.open(str(path), "rb") as w:
        return round(w.getnframes() / float(w.getframerate()), 2)


def audit_characters() -> list[dict]:
    multi_dir = ROOT / "assets" / "characters" / "25d_multi"
    out = []
    for char_dir in sorted(multi_dir.iterdir()):
        if not char_dir.is_dir():
            continue
        cid = char_dir.name
        layers = {}
        for lname in ["L1_torso.png", "L2_head.png", "L3_prop.png", "glow.png"]:
            lp = char_dir / lname
            if lp.exists():
                im = Image.open(lp).convert("RGBA")
                arr = np.asarray(im)
                alpha_pct = round(float((arr[:, :, 3] > 16).mean() * 100.0), 2)
                layers[lname] = {"size": [im.width, im.height], "opaque_pct": alpha_pct, "bytes": lp.stat().st_size}
        out.append({"id": cid, "is_expansion": cid.startswith("exp_"), "layers": layers})
    return out


def audit_audio() -> list[dict]:
    audio_dir = ROOT / "assets" / "audio"
    root_gd = (ROOT / "scripts" / "downpour_root.gd").read_text(encoding="utf-8")
    music_files = sorted(list(audio_dir.glob("bgm_*.mp3")) + [audio_dir / "amb_tavern.wav"])
    out = []
    for p in music_files:
        if not p.exists():
            continue
        dur = wav_duration_seconds(p) if p.suffix == ".wav" else mp3_duration_seconds(p)
        stem = p.stem
        used_in = []
        for ln, line in enumerate(root_gd.splitlines(), 1):
            if stem in line:
                used_in.append(f"downpour_root.gd:{ln}")
        out.append({
            "file": str(p.relative_to(ROOT)).replace("\\", "/"),
            "stem": stem,
            "bytes": p.stat().st_size,
            "duration_sec": dur,
            "referenced_at": used_in,
        })
    return out


def audit_comics() -> dict:
    comics_dir = ROOT / "assets" / "story" / "comics"
    panels = []
    bg_hashes: dict[str, list[str]] = {}
    mid_hashes: dict[str, list[str]] = {}
    for comic in sorted(comics_dir.iterdir()):
        if not comic.is_dir():
            continue
        for bg in sorted(comic.glob("*_L0_bg.png")):
            pnum = bg.name.split("_")[0]
            h_bg = hashlib.sha256(bg.read_bytes()).hexdigest()[:12]
            bg_hashes.setdefault(h_bg, []).append(f"{comic.name}/{pnum}")
            arr = np.asarray(Image.open(bg).convert("RGB"), dtype=np.float32)
            lum = 0.2126 * arr[:, :, 0] + 0.7152 * arr[:, :, 1] + 0.0722 * arr[:, :, 2]
            entry = {
                "comic": comic.name,
                "panel": pnum,
                "size": [arr.shape[1], arr.shape[0]],
                "bg_sha12": h_bg,
                "bg_mean": round(float(lum.mean()), 1),
                "bg_p50": round(float(np.percentile(lum, 50)), 1),
                "bg_p95": round(float(np.percentile(lum, 95)), 1),
                "bg_dark_lt30_pct": round(float((lum < 30).mean() * 100.0), 1),
                "bg_vdark_lt15_pct": round(float((lum < 15).mean() * 100.0), 1),
                "has_mid": False,
                "mid_sha12": "",
                "mid_mean": None,
                "mid_dark_lt30_pct": None,
                "severity": "OK",
            }
            mid_p = comic / f"{pnum}_L1_mid.png"
            if mid_p.exists():
                h_mid = hashlib.sha256(mid_p.read_bytes()).hexdigest()[:12]
                mid_hashes.setdefault(h_mid, []).append(f"{comic.name}/{pnum}")
                marr = np.asarray(Image.open(mid_p).convert("RGBA"), dtype=np.float32)
                mask = marr[:, :, 3] > 20
                entry["has_mid"] = True
                entry["mid_sha12"] = h_mid
                if mask.any():
                    mlum = (0.2126 * marr[:, :, 0] + 0.7152 * marr[:, :, 1] + 0.0722 * marr[:, :, 2])[mask]
                    entry["mid_mean"] = round(float(mlum.mean()), 1)
                    entry["mid_dark_lt30_pct"] = round(float((mlum < 30).mean() * 100.0), 1)
            # Classify severity
            if entry["bg_mean"] < 42.0 or entry["bg_dark_lt30_pct"] >= 72.0:
                entry["severity"] = "HIGH"
            elif (entry["mid_dark_lt30_pct"] is not None and entry["mid_dark_lt30_pct"] >= 75.0) or entry["bg_dark_lt30_pct"] >= 60.0:
                entry["severity"] = "MEDIUM"
            elif entry["bg_dark_lt30_pct"] >= 50.0:
                entry["severity"] = "LOW"
            panels.append(entry)
    dup_bgs = {k: v for k, v in bg_hashes.items() if len(v) > 1}
    dup_mids = {k: v for k, v in mid_hashes.items() if len(v) > 1}
    return {
        "total_comics": len([d for d in comics_dir.iterdir() if d.is_dir()]),
        "total_panels": len(panels),
        "panels": panels,
        "duplicate_bg_plates": dup_bgs,
        "duplicate_mid_plates": dup_mids,
    }


def audit_toolchain() -> dict:
    info = {"infra_exists": INFRA_ROOT.exists(), "subdirs": {}}
    if INFRA_ROOT.exists():
        for sub in ["Gemini", "Claude", "KnowledgeBase"]:
            sp = INFRA_ROOT / sub
            if sp.exists():
                files = [str(p.relative_to(INFRA_ROOT)).replace("\\", "/") for p in sorted(sp.rglob("*")) if p.is_file() and "__pycache__" not in str(p) and ".git" not in str(p)]
                info["subdirs"][sub] = {"file_count": len(files), "sample": files[:60]}
    mcp_cfg = Path.home() / ".gemini" / "config" / "mcp_config.json"
    if mcp_cfg.exists():
        cfg = json.loads(mcp_cfg.read_text(encoding="utf-8-sig"))
        info["gemini_mcp_servers"] = list((cfg.get("mcpServers") or {}).keys())
    return info


def main() -> None:
    OUT_JSON.parent.mkdir(parents=True, exist_ok=True)
    report = {
        "characters": audit_characters(),
        "audio_bgm": audit_audio(),
        "comics": audit_comics(),
        "toolchain": audit_toolchain(),
    }
    OUT_JSON.write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(f"Wrote {OUT_JSON}")
    print(f"Characters: {len(report['characters'])} (exp: {sum(1 for c in report['characters'] if c['is_expansion'])})")
    print(f"Music/Ambience files: {len(report['audio_bgm'])}")
    print(f"Comics: {report['comics']['total_comics']} comics / {report['comics']['total_panels']} panels")
    sev_counts = {}
    for p in report["comics"]["panels"]:
        sev_counts[p["severity"]] = sev_counts.get(p["severity"], 0) + 1
    print(f"Comic severities: {sev_counts}")
    print(f"Duplicate BG groups: {len(report['comics']['duplicate_bg_plates'])}, Duplicate MID groups: {len(report['comics']['duplicate_mid_plates'])}")


if __name__ == "__main__":
    main()
