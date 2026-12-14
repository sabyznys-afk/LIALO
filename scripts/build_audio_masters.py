import os
import subprocess
import numpy as np
import wave

# ==============================================================================
# LIALO PROMO AUDIO MASTERING ENGINE
# - 100% Commercially Cleared Studio-Original Phonk Stem + Authentic LIALO Audio
# - Frame-accurate theatrical SFX synchronization (30 FPS grid)
# - EBU R128 loudness mastering via FFmpeg (-14 LUFS / -1.0 dBTP ceiling)
# ==============================================================================

SR = 48000
LIALO_AUDIO = r"D:\downpour-godot\assets\audio"
CAMPAIGN_MUSIC = r"D:\downpour-godot\social_output\campaign_v4\music"
V1_AUDIO_DIR = r"D:\LIALO_PROMO_PRODUCTION\01_video01_phonk\audio"
V2_AUDIO_DIR = r"D:\LIALO_PROMO_PRODUCTION\02_video02_spotlight\audio"
os.makedirs(V1_AUDIO_DIR, exist_ok=True)
os.makedirs(V2_AUDIO_DIR, exist_ok=True)


def load_audio_stereo(path, start_sec=0.0, dur_sec=None):
    assert os.path.exists(path), f"Missing audio file: {path}"
    cmd = ["ffmpeg", "-v", "error"]
    if start_sec > 0:
        cmd += ["-ss", f"{start_sec:.3f}"]
    cmd += ["-i", path]
    if dur_sec is not None:
        cmd += ["-t", f"{dur_sec:.3f}"]
    cmd += ["-ac", "2", "-ar", str(SR), "-f", "f32le", "-"]
    raw = subprocess.check_output(cmd)
    arr = np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).copy()
    return arr


def save_wav_16bit(path, stereo_f32):
    clipped = np.clip(stereo_f32, -0.99, 0.99)
    pcm = (clipped * 32767.0).astype(np.int16)
    with wave.open(path, "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def overlay(buf, clip, start_sec, gain=1.0, fade_in=0.005, fade_out=0.02):
    n = len(clip)
    if n == 0:
        return
    c = clip.copy() * gain
    fi = min(int(fade_in * SR), n // 2)
    fo = min(int(fade_out * SR), n // 2)
    if fi > 0:
        c[:fi] *= np.linspace(0.0, 1.0, fi)[:, None]
    if fo > 0:
        c[-fo:] *= np.linspace(1.0, 0.0, fo)[:, None]
    idx = int(round(start_sec * SR))
    if idx >= len(buf) or idx + n <= 0:
        return
    src_s = max(0, -idx)
    dst_s = max(0, idx)
    length = min(n - src_s, len(buf) - dst_s)
    buf[dst_s:dst_s + length] += c[src_s:src_s + length]


def synth_sub_boom(dur=1.1, f_start=92.0, f_end=32.0, gain=0.75):
    """Clean studio sub-bass cinematic impact drop (no AI audio)."""
    t = np.linspace(0.0, dur, int(dur * SR), endpoint=False)
    freq = f_end + (f_start - f_end) * np.exp(-t * 7.5)
    phase = 2.0 * np.pi * np.cumsum(freq) / SR
    env = np.minimum(1.0, t / 0.006) * np.exp(-t * 3.6)
    sig = np.tanh(np.sin(phase) * 1.65) * env * gain
    return np.stack([sig, sig], axis=-1).astype(np.float32)


def synth_spotlight_click(gain=0.45):
    """Crisp heavy theatrical breaker-switch click for overhead spotlight snaps."""
    dur = 0.22
    t = np.linspace(0.0, dur, int(dur * SR), endpoint=False)
    rng = np.random.default_rng(123)
    # Mechanical relay clack + low thump resonance
    clack = rng.standard_normal(len(t)) * np.exp(-t * 140.0) * 0.55
    thump = np.sin(2.0 * np.pi * (140.0 * np.exp(-t * 18.0) + 52.0) * t) * np.exp(-t * 24.0) * 0.85
    metal = np.sin(2.0 * np.pi * 1420.0 * t) * np.exp(-t * 55.0) * 0.22
    sig = (clack + thump + metal) * gain
    return np.stack([sig, sig], axis=-1).astype(np.float32)


def synth_riser(dur=1.4, gain=0.32):
    """Filtered tension sweep rising into a beat drop."""
    t = np.linspace(0.0, dur, int(dur * SR), endpoint=False)
    u = t / dur
    freq = 65.0 * (2.0 ** (u * 3.8))
    phase = 2.0 * np.pi * np.cumsum(freq) / SR
    sig = (np.sin(phase) * 0.65 + np.sin(phase * 1.5) * 0.35) * (u ** 2.4) * gain
    # Tiny stereo widen
    sig_r = (np.sin(phase * 1.003) * 0.65 + np.sin(phase * 1.502) * 0.35) * (u ** 2.4) * gain
    return np.stack([sig, sig_r], axis=-1).astype(np.float32)


def master_loudnorm(raw_wav, final_wav, target_i=-14.0, target_tp=-1.0):
    subprocess.check_call([
        "ffmpeg", "-y", "-v", "error", "-i", raw_wav,
        "-af", f"loudnorm=I={target_i}:TP={target_tp}:LRA=9,alimiter=limit=0.89:attack=3:release=40",
        "-ar", str(SR), "-ac", "2", "-c:a", "pcm_s16le", final_wav
    ])
    # Measure final loudness
    p = subprocess.run(
        ["ffmpeg", "-i", final_wav, "-af", "ebur128=peak=true", "-f", "null", "-"],
        capture_output=True, text=True
    )
    summary = [l.strip() for l in p.stderr.splitlines() if "I:" in l or "Peak:" in l][-4:]
    print(f"[AUDIO_MASTER] {os.path.basename(final_wav)} -> {' | '.join(summary)}")


def build_video02_audio():
    """Video 02 (18.00s): Atmospheric Theatrical Cinematic Soundtrack + Spotlight SFX."""
    dur = 18.00
    buf = np.zeros((int(dur * SR), 2), dtype=np.float32)

    # Authentic LIALO dramatic Seal Guardian orchestral theme (starting at dramatic build @ 5.0s)
    bgm = load_audio_stereo(os.path.join(LIALO_AUDIO, "bgm_boss_final.mp3"), start_sec=5.0, dur_sec=18.2)
    amb = load_audio_stereo(os.path.join(LIALO_AUDIO, "amb_tavern.wav"), start_sec=0.0, dur_sec=16.0)

    # Shape theatrical dynamic envelope on BGM (quiet suspense -> blackout breath -> 5-boss crescendo -> Capone climax -> fading outro)
    t_bgm = np.linspace(0.0, len(bgm) / SR, len(bgm), endpoint=False)
    env = np.interp(
        t_bgm,
        [0.0, 0.3, 3.8, 4.05, 4.25, 4.55, 10.20, 10.45, 12.00, 12.20, 14.95, 15.20, 16.80, 18.00],
        [0.25, 0.52, 0.68, 0.12, 0.12, 0.72, 0.85,  1.05,  0.22,  1.00,  0.18,  0.65,  0.42,  0.00]
    )
    bgm *= env[:, None]
    overlay(buf, bgm, 0.0, gain=0.88, fade_in=0.15, fade_out=0.60)
    overlay(buf, amb, 0.0, gain=0.09, fade_in=0.3, fade_out=1.2)

    # Load authentic LIALO SFX
    sfx_whoosh = load_audio_stereo(os.path.join(LIALO_AUDIO, "sfx_card_throw_whoosh.wav"))
    sfx_crack = load_audio_stereo(os.path.join(LIALO_AUDIO, "sfx_comic_seal_crack.mp3"))
    sfx_ignite = load_audio_stereo(os.path.join(LIALO_AUDIO, "sfx_bankai_ignite.mp3"))
    sfx_ace = load_audio_stereo(os.path.join(LIALO_AUDIO, "sfx_card_ace_strike.mp3"))
    sfx_fujara = load_audio_stereo(os.path.join(LIALO_AUDIO, "sfx_splash_fujara.wav"))

    click = synth_spotlight_click(gain=0.52)
    boom_heavy = synth_sub_boom(dur=1.25, f_start=88.0, f_end=30.0, gain=0.72)
    boom_med = synth_sub_boom(dur=0.75, f_start=96.0, f_end=36.0, gain=0.48)

    # Exact 30 FPS Frame-Synchronized Theatrical Sound Design:
    # f=3 (0.10s): Center Spotlight SNAPS ON
    overlay(buf, click, 0.10, gain=1.0)
    overlay(buf, boom_med, 0.10, gain=0.85)
    # f=24 (0.80s): 3D Card glints and flips to CERVEN_7
    overlay(buf, sfx_whoosh, 0.78, gain=0.45)
    # f=98 (3.27s): Card descends & golden shockwave ring expands
    overlay(buf, sfx_crack, 3.25, gain=0.55)
    overlay(buf, boom_heavy, 3.28, gain=0.80)
    # f=123 (4.10s): Blackout click
    overlay(buf, click, 4.10, gain=0.60)

    # Bosses 1..4 Spotlight Snaps (f=138, 183, 228, 273 -> 4.60s, 6.10s, 7.60s, 9.10s)
    for t_snap in [4.60, 6.10, 7.60, 9.10]:
        overlay(buf, click, t_snap, gain=1.05)
        overlay(buf, boom_med, t_snap, gain=0.78)
    # Tension riser before 5-spotlight wide reveal
    overlay(buf, synth_riser(dur=1.0, gain=0.28), 9.30, gain=1.0)

    # f=310 (10.33s): ALL FIVE SPOTLIGHTS WIDE REVEAL!
    overlay(buf, click, 10.33, gain=1.15)
    overlay(buf, boom_heavy, 10.33, gain=1.05)
    overlay(buf, sfx_ignite, 10.35, gain=0.52)

    # f=364 (12.13s): Outer 4 Spotlights SNAP OFF -> AL CAPONE DRAMATIC REVEAL!
    overlay(buf, click, 12.10, gain=1.20)
    overlay(buf, boom_heavy, 12.13, gain=1.05)
    overlay(buf, sfx_ace, 12.18, gain=0.48)
    overlay(buf, sfx_whoosh, 13.00, gain=0.42)  # 3D card glides across foreground

    # f=460 (15.33s): LIALO Logo Finale spotlight & signature Fujara harmonic ring
    overlay(buf, click, 15.33, gain=0.85)
    overlay(buf, boom_med, 15.33, gain=0.72)
    overlay(buf, sfx_fujara, 15.36, gain=0.58, fade_out=0.65)

    raw_p = os.path.join(V2_AUDIO_DIR, "02_spotlight_raw.wav")
    final_p = os.path.join(V2_AUDIO_DIR, "02_spotlight_master.wav")
    save_wav_16bit(raw_p, buf)
    master_loudnorm(raw_p, final_p, target_i=-14.5, target_tp=-1.2)


def build_video01_audio():
    """Video 01 (20.50s): Commercially Cleared Phonk Gameplay Edit Audio Master (142 BPM)."""
    dur = 20.50
    buf = np.zeros((int(dur * SR), 2), dtype=np.float32)

    # 100% commercially cleared studio-original Phonk stem (142 BPM, beat = 0.4225s)
    phonk_full = load_audio_stereo(os.path.join(CAMPAIGN_MUSIC, "v1_gaming_phonk_trap_v5.wav"), start_sec=0.0, dur_sec=22.0)
    # Also layer dark electronic/trap harmonic punch for bass weight
    phonk_sub = load_audio_stereo(os.path.join(CAMPAIGN_MUSIC, "v2_phonk_chaos_v5.wav"), start_sec=0.0, dur_sec=20.0)

    # Hook intro (0.00s..1.78s): filtered dark pulse + tension riser -> dead-stop silence pocket (1.78s..1.90s) -> MASSIVE DROP @ 1.90s!
    intro_bed = load_audio_stereo(os.path.join(LIALO_AUDIO, "bgm_boss_final.mp3"), start_sec=2.0, dur_sec=1.80)
    overlay(buf, intro_bed, 0.0, gain=0.42, fade_in=0.05, fade_out=0.14)
    overlay(buf, synth_riser(dur=1.25, gain=0.42), 0.55, gain=1.0, fade_out=0.03)

    # Main Phonk Drop starts at EXACTLY 1.90s (aligning beat 0 of v1_gaming_phonk_trap_v5 directly onto 1.90s!)
    main_len = int((dur - 1.90) * SR)
    main_bed = phonk_full[:main_len].copy()
    t_m = np.linspace(0.0, len(main_bed) / SR, len(main_bed), endpoint=False)
    # Duck cleanly for logo reveal tail (17.55s..20.50s -> 15.65s..18.60s into main_bed)
    env_m = np.interp(t_m, [0.0, 0.02, 15.50, 15.70, 17.60, 18.60], [0.0, 1.0, 1.0, 0.42, 0.25, 0.0])
    main_bed *= env_m[:, None]
    overlay(buf, main_bed, 1.90, gain=0.95, fade_in=0.005, fade_out=0.25)

    # Subtle secondary Phonk chaos texture during Power VFX blitz (3.59s..7.82s) & Boss Gauntlet (11.20s..15.85s)
    overlay(buf, phonk_sub[:int(4.23 * SR)], 3.59, gain=0.28, fade_in=0.05, fade_out=0.15)
    overlay(buf, phonk_sub[:int(4.65 * SR)], 11.20, gain=0.32, fade_in=0.05, fade_out=0.15)

    # Authentic LIALO Gameplay SFX hits!
    sfx_slam = load_audio_stereo(os.path.join(LIALO_AUDIO, "sfx_anim_combo_slam.mp3"))
    sfx_whoosh = load_audio_stereo(os.path.join(LIALO_AUDIO, "sfx_card_throw_whoosh.wav"))
    sfx_crack = load_audio_stereo(os.path.join(LIALO_AUDIO, "sfx_comic_seal_crack.mp3"))
    sfx_ignite = load_audio_stereo(os.path.join(LIALO_AUDIO, "sfx_bankai_ignite.mp3"))
    sfx_ace = load_audio_stereo(os.path.join(LIALO_AUDIO, "sfx_card_ace_strike.mp3"))
    sfx_seven = load_audio_stereo(os.path.join(LIALO_AUDIO, "sfx_card_seven_curse.mp3"))
    sfx_ghost = load_audio_stereo(os.path.join(LIALO_AUDIO, "sfx_btn_ghost_curse.mp3"))
    sfx_coins = load_audio_stereo(os.path.join(LIALO_AUDIO, "sfx_relic_coin_purse.mp3"))
    sfx_fujara = load_audio_stereo(os.path.join(LIALO_AUDIO, "sfx_splash_fujara.wav"))

    boom_drop = synth_sub_boom(dur=1.15, f_start=110.0, f_end=32.0, gain=0.95)
    boom_punch = synth_sub_boom(dur=0.45, f_start=105.0, f_end=38.0, gain=0.65)

    # 0.30s: Hook CERVEN_7 Card SLAMS onto walnut table!
    overlay(buf, sfx_whoosh, 0.12, gain=0.55)
    overlay(buf, sfx_slam, 0.33, gain=0.85)
    overlay(buf, boom_punch, 0.33, gain=0.72)

    # 1.90s: MASSIVE PHONK BEAT DROP #1!
    overlay(buf, boom_drop, 1.90, gain=1.05)
    overlay(buf, sfx_crack, 1.90, gain=0.72)

    # Power Card VFX Beat-Synced Cuts (3.59s Storm, 4.85s Hex, 6.12s Vampire, 6.97s Phoenix/Ra)
    overlay(buf, sfx_ace, 3.59, gain=0.72)
    overlay(buf, boom_punch, 3.59, gain=0.65)
    overlay(buf, sfx_ghost, 4.85, gain=0.70)
    overlay(buf, boom_punch, 4.85, gain=0.65)
    overlay(buf, sfx_seven, 6.12, gain=0.72)
    overlay(buf, sfx_ignite, 6.97, gain=0.65)

    # Gameplay & Relics Showcase (7.82s Egypt, 9.09s Bohemia, 10.35s Lobby Maelstrom)
    overlay(buf, sfx_coins, 7.82, gain=0.68)
    overlay(buf, sfx_whoosh, 9.09, gain=0.62)
    overlay(buf, sfx_slam, 10.35, gain=0.68)

    # 5-Boss Beat-Drop Gauntlet (11.20s, 12.05s, 12.89s, 13.74s, 14.58s — exact 2-beat intervals!)
    boss_sfx = [sfx_ignite, sfx_ace, sfx_crack, sfx_seven, sfx_slam]
    for i, t_b in enumerate([11.20, 12.05, 12.89, 13.74, 14.58]):
        overlay(buf, boom_punch, t_b, gain=0.78 if i < 4 else 1.0)
        overlay(buf, boss_sfx[i], t_b, gain=0.65)

    # Climax rapid combo slam (15.85s..17.55s)
    overlay(buf, sfx_whoosh, 15.85, gain=0.65)
    overlay(buf, sfx_ace, 16.42, gain=0.70)
    overlay(buf, sfx_crack, 16.98, gain=0.75)

    # 17.55s: Premium 3D LIALO Logo Finale + Fujara ring
    overlay(buf, boom_drop, 17.55, gain=0.95)
    overlay(buf, sfx_fujara, 17.62, gain=0.62, fade_out=0.55)

    raw_p = os.path.join(V1_AUDIO_DIR, "01_phonk_raw.wav")
    final_p = os.path.join(V1_AUDIO_DIR, "01_phonk_master.wav")
    save_wav_16bit(raw_p, buf)
    master_loudnorm(raw_p, final_p, target_i=-13.5, target_tp=-1.0)


if __name__ == "__main__":
    build_video02_audio()
    build_video01_audio()
    print("[AUDIO_MASTER] Both audio masters completed cleanly.")
