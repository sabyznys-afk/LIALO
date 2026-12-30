import json
import os
import subprocess
import numpy as np

OUT_DIR = r"D:\downpour-godot-wt-expansion\marketing\tiktok\milestone_2\projects"
AUDIO_SRC = r"D:\downpour-godot-wt-expansion\marketing\tiktok\milestone_2\audio_sources"
GAME_AUDIO = r"D:\downpour-godot-wt-expansion\assets\audio"

TRACKS = [
    {
        "id": "01",
        "slug": "01_history_is_your_playing_field",
        "path": os.path.join(AUDIO_SRC, "01_atlasaudio_cinematic_orchestral_635578.mp3"),
        "source": "Pixabay Music (AtlasAudio, ID 635578, no Content ID)",
        "target_dur": 22.0,
        "min_start": 4.0,
    },
    {
        "id": "02",
        "slug": "02_13_eras_one_table",
        "path": os.path.join(AUDIO_SRC, "02_tunetank_historical_cinematic_348343.mp3"),
        "source": "Pixabay Music (Tunetank, ID 348343, YT Content ID Registered)",
        "target_dur": 24.0,
        "min_start": 6.0,
    },
    {
        "id": "03",
        "slug": "03_meet_your_opponent",
        "path": os.path.join(AUDIO_SRC, "03_sub_clair_phonk_hard_instrumental_630140.mp3"),
        "source": "Pixabay Music (Sub_Clair, ID 630140, YT Content ID Registered)",
        "target_dur": 21.0,
        "min_start": 8.0,
    },
    {
        "id": "04",
        "slug": "04_the_table_remembers",
        "path": os.path.join(GAME_AUDIO, "bgm_comic_global_opening.mp3"),
        "source": "LIALO First-Party Studio Stem (bgm_comic_global_opening.mp3)",
        "target_dur": 22.0,
        "min_start": 0.0,
    },
    {
        "id": "05",
        "slug": "05_one_more_round",
        "path": os.path.join(GAME_AUDIO, "bgm_boss_final.mp3"),
        "source": "LIALO First-Party Studio Stem (bgm_boss_final.mp3)",
        "target_dur": 22.0,
        "min_start": 4.0,
    },
]

SR = 22050
HOP = 512  # ~23.2 ms


def decode_mono(path: str) -> np.ndarray:
    cmd = [
        "ffmpeg", "-v", "error", "-i", path,
        "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"
    ]
    raw = subprocess.check_output(cmd)
    return np.frombuffer(raw, dtype=np.float32)


def analyze_track(info: dict) -> dict:
    samples = decode_mono(info["path"])
    total_dur = len(samples) / SR
    n_frames = len(samples) // HOP
    frames = samples[: n_frames * HOP].reshape(n_frames, HOP)
    rms = np.sqrt(np.mean(frames * frames, axis=1) + 1e-12)
    fps = SR / HOP

    # Low-end / bass energy via simple 1-pole low-pass ~180Hz
    alpha = np.exp(-2.0 * np.pi * 180.0 / SR)
    low = np.empty_like(samples)
    # Vectorized chunk approx via moving average for speed & reliability
    win = int(SR / 180)
    kernel = np.ones(win, dtype=np.float32) / win
    low = np.convolve(samples, kernel, mode="same")
    low_frames = low[: n_frames * HOP].reshape(n_frames, HOP)
    low_rms = np.sqrt(np.mean(low_frames * low_frames, axis=1) + 1e-12)

    # Onset flux (positive energy jump)
    diff_rms = np.maximum(0.0, np.diff(rms, prepend=rms[0]))
    diff_low = np.maximum(0.0, np.diff(low_rms, prepend=low_rms[0]))
    onset = diff_rms / (np.max(diff_rms) + 1e-9) * 0.55 + diff_low / (np.max(diff_low) + 1e-9) * 0.45

    seg_dur = min(info["target_dur"], max(15.0, total_dur - 0.5))
    seg_frames = int(seg_dur * fps)
    min_f = int(min(info["min_start"], max(0.0, total_dur - seg_dur)) * fps)
    max_f = max(min_f, n_frames - seg_frames - 1)

    # Find segment with highest dynamic build -> drop contrast (high peak + rising slope + strong avg)
    best_score = -1.0
    best_start = min_f
    step = max(1, int(fps * 0.5))
    for s in range(min_f, max_f + 1, step):
        seg = rms[s : s + seg_frames]
        head = np.mean(seg[: seg_frames // 3])
        tail = np.mean(seg[seg_frames // 3 :])
        peak = np.percentile(seg, 95)
        contrast = max(0.0, tail - head * 0.75)
        # Prefer strong energy AND dramatic drop contrast
        score = float(np.mean(seg) * 1.1 + peak * 0.7 + contrast * 1.8)
        if score > best_score:
            best_score = score
            best_start = s

    t_start = round(best_start / fps, 2)
    t_end = round(t_start + seg_dur, 2)
    seg_onset = onset[best_start : best_start + seg_frames]
    seg_rms = rms[best_start : best_start + seg_frames]

    # Pick drop moment (largest jump from preceding 1.5s mean to next 1.5s mean inside 15%..65% of clip)
    w = int(fps * 1.2)
    drop_idx = int(seg_frames * 0.25)
    best_jump = -1e9
    for i in range(max(w, int(seg_frames * 0.12)), min(seg_frames - w, int(seg_frames * 0.65))):
        jump = float(np.mean(seg_rms[i : i + w]) - np.mean(seg_rms[i - w : i]))
        if jump > best_jump:
            best_jump = jump
            drop_idx = i
    drop_t = round(drop_idx / fps, 2)

    # Peak-pick onset beats (min 0.32s spacing)
    min_gap = int(fps * 0.32)
    thresh = float(np.percentile(seg_onset, 72))
    beats = []
    last_i = -min_gap
    for i in range(1, len(seg_onset) - 1):
        if seg_onset[i] >= thresh and seg_onset[i] >= seg_onset[i - 1] and seg_onset[i] >= seg_onset[i + 1]:
            if i - last_i >= min_gap:
                beats.append(round(i / fps, 2))
                last_i = i

    # Estimate rough BPM from median inter-beat interval
    if len(beats) > 4:
        ibis = np.diff(beats)
        med = float(np.median(ibis[(ibis >= 0.32) & (ibis <= 1.2)])) if np.any((ibis >= 0.32) & (ibis <= 1.2)) else 0.5
        bpm = round(60.0 / med, 1)
    else:
        bpm = 120.0

    # Top 8 strongest accent hits
    strong = sorted(
        [(float(seg_onset[int(b * fps)]), b) for b in beats if int(b * fps) < len(seg_onset)],
        reverse=True,
    )[:8]
    accents = sorted(b for _, b in strong)

    return {
        "id": info["id"],
        "slug": info["slug"],
        "audio_path": info["path"],
        "source": info["source"],
        "track_duration_sec": round(total_dur, 2),
        "segment_start_sec": t_start,
        "segment_end_sec": t_end,
        "segment_duration_sec": round(seg_dur, 2),
        "drop_sec": drop_t,
        "estimated_bpm": bpm,
        "strong_accents_sec": accents,
        "beats_sec": beats,
    }


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    summary = []
    for info in TRACKS:
        res = analyze_track(info)
        vdir = os.path.join(OUT_DIR, f"video_{info['id']}")
        os.makedirs(vdir, exist_ok=True)
        out = os.path.join(vdir, "beat_analysis.json")
        with open(out, "w", encoding="utf-8") as f:
            json.dump(res, f, indent=2)
        summary.append(res)
        print(
            f"V{res['id']} | dur={res['track_duration_sec']}s | seg={res['segment_start_sec']}->{res['segment_end_sec']}s ({res['segment_duration_sec']}s) "
            f"| drop={res['drop_sec']}s | bpm={res['estimated_bpm']} | beats={len(res['beats_sec'])} | accents={res['strong_accents_sec']}"
        )
    with open(os.path.join(OUT_DIR, "all_beats_summary.json"), "w", encoding="utf-8") as f:
        json.dump(summary, f, indent=2)


if __name__ == "__main__":
    main()
