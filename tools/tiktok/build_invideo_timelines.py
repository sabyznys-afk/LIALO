import json
import subprocess
import uuid
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

ROOT = Path("d:/downpour-godot")
ASSET_DIR = ROOT / "social_output" / "invideo_assets"
CLIPS_DIR = ASSET_DIR / "clips"
VO_DIR = ASSET_DIR / "voiceovers"
AUDIO_DIR = ROOT / "assets" / "audio"
VOICE_MANIFEST = json.loads((ASSET_DIR / "voice_manifest.json").read_text(encoding="utf-8"))
ASSET_MAP: Dict[str, str] = json.loads((ASSET_DIR / "invideo_asset_map.json").read_text(encoding="utf-8"))
FFPROBE = "C:/Users/arnos/scoop/shims/ffprobe.exe"
PROJECT_URL = "https://invideo.io/@arnot-431844/lialo-5-tiktok-videos-en"
FPS = 30

EDIT_URLS: Dict[str, str] = {
    "v1_uno_roguelike": f"{PROJECT_URL}/tree/main/seq-1.1",
    "v2_power_cards": f"{PROJECT_URL}/tree/main/seq-2.1",
    "v3_caesar_capone": f"{PROJECT_URL}/tree/main/seq-3.1",
    "v4_meme_cozy": f"{PROJECT_URL}/tree/main/seq-4.1",
    "v5_meme_scope_creep": f"{PROJECT_URL}/tree/main/seq-5.1",
}

_DUR_CACHE: Dict[str, float] = {}


def media_dur(filename: str) -> float:
    if filename in _DUR_CACHE:
        return _DUR_CACHE[filename]
    for folder in (CLIPS_DIR, VO_DIR, AUDIO_DIR):
        p = folder / filename
        if p.exists():
            out = subprocess.check_output(
                [FFPROBE, "-v", "error", "-show_entries", "format=duration", "-of", "default=noprint_wrappers=1:nokey=1", str(p)],
                text=True,
            ).strip()
            d = float(out)
            _DUR_CACHE[filename] = d
            return d
    return 10.0


def run_cli(args: List[str]) -> Dict[str, Any]:
    proc = subprocess.run(["invideo"] + args, capture_output=True, text=True)
    if proc.returncode != 0:
        raise RuntimeError(f"CLI error ({' '.join(args[:4])}):\nSTDOUT: {proc.stdout}\nSTDERR: {proc.stderr}")
    lines = [ln.strip() for ln in proc.stdout.splitlines() if ln.strip().startswith("{")]
    return json.loads(lines[-1]) if lines else {"raw": proc.stdout}


def show_edit(edit_url: str, mode: str = "overview", collection: str = "", parent_id: str = "") -> Dict[str, Any]:
    args = ["edit", "show", edit_url, "--as", "lialo_editor", "--mode", mode, "--json"]
    if collection:
        args += ["--collection", collection, "--limit", "100"]
    if parent_id:
        args += ["--parent-id", parent_id]
    return run_cli(args)


def apply_ops(edit_url: str, token: str, ops: List[Dict[str, Any]], label: str) -> Dict[str, Any]:
    tmp = ASSET_DIR / f"_ops_{label}.json"
    tmp.write_text(json.dumps(ops, indent=2), encoding="utf-8")
    arg = f"@{tmp}"
    dry = run_cli(["edit", "change", edit_url, "--as", "lialo_editor", "--timeline", "T1", "--token", token, "--operations", arg, "--dry-run", "--json"])
    if dry.get("ok") is False or dry.get("errors"):
        raise RuntimeError(f"Dry-run failed on {label}: {dry}")
    res = run_cli(["edit", "change", edit_url, "--as", "lialo_editor", "--timeline", "T1", "--token", token, "--operations", arg, "--json"])
    return res


def reset_timeline(edit_url: str) -> str:
    st = show_edit(edit_url, mode="window")
    tok = str(st["state_token"])
    clips_res = show_edit(edit_url, mode="collection", collection="clip")
    acclips_res = show_edit(edit_url, mode="collection", collection="audio_clip")
    tracks_res = show_edit(edit_url, mode="collection", collection="track")
    afx_res = show_edit(edit_url, mode="collection", collection="audio_effect")
    extra_tracks = [
        tr["id"]
        for tr in tracks_res.get("objects", [])
        if tr.get("id") not in {"V1", "V2", "V3", "A1", "A2", "A3"}
    ]
    non_proj_afx = [
        ae["id"]
        for ae in afx_res.get("objects", [])
        if ae.get("scope") != "project"
    ]
    has_items = (
        bool(clips_res.get("objects"))
        or bool(acclips_res.get("objects"))
        or bool(extra_tracks)
        or bool(non_proj_afx)
    )
    if has_items:
        ops: List[Dict[str, Any]] = []
        for ae_id in non_proj_afx:
            ops.append({"op": "remove_audio_effect", "effect": ae_id})
        for tr in ("V1", "V2", "V3", "A1", "A2", "A3"):
            ops.append({"op": "clear_track", "track": tr})
        for tr_id in extra_tracks:
            ops.append({"op": "delete_track", "track": tr_id})
        res = apply_ops(edit_url, tok, ops, f"clear_{edit_url.rsplit('/', 1)[-1]}")
        tok = str(res["state_token"])
    return tok


def f_of(sec: float) -> int:
    return int(round(sec * FPS))


def build_spec(vid_id: str) -> Dict[str, Any]:
    vo = VOICE_MANIFEST[vid_id]
    lines = vo["lines"]
    tot_s = float(vo["duration_s"])
    vo_file = Path(vo["voiceover_path"]).name

    # Helper to get timestamp boundaries cleanly from actual synthesized AI voiceover!
    def L(idx: int) -> Dict[str, Any]:
        return lines[idx]

    if vid_id == "v1_uno_roguelike":
        t_intro_end = L(1)["end"] + 0.15
        t_rules_end = L(2)["end"] + 0.18
        t_chalice_end = L(3)["end"] + 0.25  # 0.4s silence drop right before Power Card reveal!
        t_vamp_end = (L(4)["start"] + L(4)["end"]) * 0.52
        t_mir_end = L(4)["end"] + 0.15
        t_deck_end = L(5)["end"] - 1.2
        t_cap_end = tot_s - 2.35
        t_logo_end = tot_s + 0.40
        shots = [
            (["lobby_02_maelstrom.mp4", "lobby_01_rose.mp4", "lobby_05_ouroboros.mp4"], 0.0, t_intro_end, 0.0, False, None),
            (["gp_battle_table.mp4", "gp_comics_story.mp4"], t_intro_end, t_rules_end, 0.0, True, "impact"),
            (["gp_relics_table.mp4", "gp_battle_table.mp4"], t_rules_end, t_chalice_end, 0.0, False, None),
            (["pwr_vampire.mp4", "pwr_jester.mp4"], t_chalice_end, t_vamp_end, 0.2, True, "shake_flash"),
            (["pwr_mirror.mp4"], t_vamp_end, t_mir_end, 0.4, True, "cross_zoom"),
            (["map_antika.mp4", "map_rim.mp4", "map_stredovek.mp4", "map_objavy.mp4", "map_prohibicia.mp4"], t_mir_end, t_deck_end, 0.0, False, None),
            (["boss_capone.mp4"], t_deck_end, t_cap_end, 0.0, True, "impact"),
            (["lialo_logo_end.mp4"], t_cap_end, t_logo_end, 0.0, False, "fade"),
        ]
        music_segments = [
            ("bgm_battle_epic.mp3", 0.0, t_chalice_end - 0.35, 12.0),
            ("bgm_battle_epic.mp3", t_chalice_end, t_logo_end, 38.0),
        ]
        sfx = [
            (L(2)["start"] + 1.2, "sfx_card_slam.mp3", -3.0),
            (t_chalice_end - 0.05, "sfx_power_vampire_master.mp3", -1.5),
            (t_vamp_end - 0.05, "sfx_power_mirror_impact.mp3", -2.0),
            (t_deck_end - 0.05, "sfx_comic_wooden_slam.mp3", -2.5),
            (t_cap_end, "sfx_win.mp3", -4.5),
        ]
        texts = [
            (0.05, L(0)["end"] + 0.5, "REMEMBER UNO?", 0, -440, "#fff6df", "#140c08eb", 64),
            (L(1)["start"], t_intro_end, "PLAY FOR YOUR LIFE", 0, 420, "#ff5c5c", "#18080aeb", 56),
            (t_rules_end, t_chalice_end - 0.3, "STACK +2 • STRIKE ♥ HP", 0, 420, "#ffd86b", "#140e08eb", 48),
            (t_chalice_end, t_vamp_end, "VAMPIRE LEECH", 0, 430, "#ff6870", "#16080aeb", 58),
            (t_vamp_end, t_mir_end, "MIRROR GATE", 0, 430, "#a8dcff", "#09101ceb", 58),
            (t_mir_end, t_deck_end, "EVOLVE ACROSS 5 ERAS", 0, -430, "#ffd86b", "#160e08eb", 50),
            (t_deck_end, t_cap_end, "UNTIL AL CAPONE", 0, -430, "#ff8855", "#180a08eb", 56),
            (t_cap_end + 0.1, t_logo_end, "Would you survive Act I?", 0, 430, "#ffffff", "#1d140aeb", 50),
        ]
        grade = {"contrast_delta": 0.07, "saturation_delta": 0.06, "temperature": 0.06, "vignette": 0.28}

    elif vid_id == "v2_power_cards":
        t_hook = L(0)["end"] + 0.15
        t_hijack = L(1)["end"] + 0.25  # silence before Vampire
        t_vamp = L(2)["end"] + 0.12
        t_mir = L(3)["end"] + 0.12
        t_frost = L(4)["end"] + 0.10
        t_hex = L(5)["end"] + 0.20
        t_outro = min(L(6)["end"] - 0.8, tot_s - 2.25)
        t_end = tot_s + 0.40
        shots = [
            (["gp_battle_table.mp4"], 0.0, t_hook, 0.2, False, None),
            (["lobby_04_clockwork.mp4", "lobby_02_maelstrom.mp4", "lobby_05_ouroboros.mp4"], t_hook, t_hijack, 0.0, True, "impact"),
            (["pwr_vampire.mp4", "gp_battle_table.mp4"], t_hijack, t_vamp, 0.1, True, "shake_flash"),
            (["pwr_mirror.mp4", "gp_relics_table.mp4"], t_vamp, t_mir, 0.15, True, "cross_zoom"),
            (["pwr_plague.mp4", "pwr_jester.mp4"], t_mir, t_frost, 0.4, True, "glitch"),
            (["pwr_hex.mp4", "pwr_storm.mp4"], t_frost, t_hex, 0.2, True, "impact"),
            (["pwr_storm.mp4", "lobby_01_rose.mp4", "pwr_vampire.mp4"], t_hex, t_outro, 0.3, True, "shake_flash"),
            (["lialo_logo_end.mp4"], t_outro, t_end, 0.0, False, "fade"),
        ]
        music_segments = [
            ("bgm_battle_intense.mp3", 0.0, t_hijack - 0.32, 6.0),
            ("bgm_battle_intense.mp3", t_hijack, t_end, 28.0),
        ]
        sfx = [
            (t_hook - 0.04, "sfx_card_slam.mp3", -3.0),
            (t_hijack - 0.05, "sfx_power_vampire_master.mp3", -1.5),
            (t_vamp - 0.05, "sfx_power_mirror_impact.mp3", -2.0),
            (t_mir - 0.05, "sfx_power_plague_impact.mp3", -2.0),
            (t_frost - 0.05, "sfx_power_hex_impact.mp3", -2.0),
            (t_hex - 0.05, "sfx_power_storm_impact.mp3", -2.5),
        ]
        texts = [
            (0.1, t_hook, "TINY CARD SPARKLES?", 0, -540, "#e6eef8", "#10141ceb", 54),
            (t_hook, t_hijack - 0.2, "ONE CARD HIJACKS THE ROOM", 0, -450, "#ffd86b", "#140d07eb", 52),
            (t_hijack, t_vamp, "VAMPIRE LEECH (-15 PTS)", 0, 440, "#ff6870", "#16080aeb", 52),
            (t_vamp, t_mir, "MIRROR GATE (SHARD REFLECT)", 0, 440, "#a8dcff", "#09101ceb", 48),
            (t_mir, t_frost, "FROST BLIGHT", 0, 440, "#8cecff", "#08141eeb", 58),
            (t_frost, t_hex, "SHADOW HEX", 0, 440, "#d498ff", "#140a1ceb", 58),
            (t_outro + 0.05, t_end, "15 Cards. Pick 1.", 0, 430, "#ffd86b", "#140e08eb", 54),
        ]
        grade = {"contrast_delta": 0.08, "saturation_delta": 0.07, "temperature": 0.04, "vignette": 0.30}

    elif vid_id == "v3_caesar_capone":
        t_hook = L(0)["end"] + 0.15
        t_theo = L(1)["end"] + 0.15
        t_comics = L(2)["end"] + 0.20
        # Split Line 4 across 4 historical eras smoothly!
        e_start = L(3)["start"]
        e_dur = (L(3)["end"] - e_start) / 4.0
        t_e1 = e_start + e_dur
        t_e2 = e_start + e_dur * 2.0
        t_e3 = e_start + e_dur * 3.0
        t_e4 = L(3)["end"] + 0.25  # slight tension pause before Capone!
        t_cap = L(4)["end"] + 0.15
        t_craft = min(L(5)["end"] - 1.5, tot_s - 2.35)
        t_end = tot_s + 0.40
        shots = [
            (["boss_caesar.mp4", "lobby_02_maelstrom.mp4"], 0.0, t_hook * 0.55, 0.0, False, None),
            (["boss_capone.mp4", "map_prohibicia.mp4"], t_hook * 0.55, t_hook, 0.5, True, "impact"),
            (["boss_theodoric.mp4", "lobby_01_rose.mp4", "gp_battle_table.mp4"], t_hook, t_theo, 0.0, False, None),
            (["gp_comics_story.mp4", "map_stredovek.mp4"], t_theo, t_comics, 0.0, False, "cross_zoom"),
            (["boss_ramesses.mp4", "map_antika.mp4"], t_comics, t_e1, 0.0, True, "impact"),
            (["boss_caesar.mp4", "map_rim.mp4"], t_e1, t_e2, 0.3, True, "impact"),
            (["boss_charles.mp4", "map_stredovek.mp4"], t_e2, t_e3, 0.2, True, "impact"),
            (["boss_anne.mp4", "map_objavy.mp4"], t_e3, t_e4, 0.2, True, "impact"),
            (["boss_capone.mp4", "map_prohibicia.mp4", "boss_capone.mp4"], t_e4, t_cap, 0.1, True, "shake_flash"),
            (["gp_relics_table.mp4", "pwr_hex.mp4", "lobby_05_ouroboros.mp4"], t_cap, t_craft, 0.0, False, None),
            (["lialo_logo_end.mp4"], t_craft, t_end, 0.0, False, "fade"),
        ]
        music_segments = [
            ("bgm_campaign_map.mp3", 0.0, t_e4 - 0.30, 8.0),
            ("bgm_battle_intense.mp3", t_e4, t_end, 44.0),
        ]
        sfx = [
            (0.05, "sfx_relic_soul_bell.mp3", -3.0),
            (t_theo, "sfx_comic_seal_crack.mp3", -3.0),
            (t_e4 - 0.06, "sfx_bankai_ignite.mp3", -1.5),
            (t_e4 + 0.25, "sfx_comic_wooden_slam.mp3", -2.0),
            (t_craft, "sfx_win.mp3", -4.5),
        ]
        texts = [
            (0.1, t_hook, "WHY ARE THEY AT ONE TABLE?", 0, -540, "#ffffff", "#120c08eb", 50),
            (t_hook, t_theo, "MAGISTER THEODORIC", 0, 430, "#66e8ff", "#091318eb", 54),
            (t_theo, t_comics, "22 HAND-INKED COMICS", 0, -440, "#ffd86b", "#140e08eb", 50),
            (t_comics, t_e1, "RAMESSES II", 0, 430, "#ffd86b", "#140e08eb", 56),
            (t_e1, t_e2, "JULIUS CAESAR", 0, 430, "#ff7c5c", "#180a08eb", 56),
            (t_e2, t_e3, "KING CHARLES IV", 0, 430, "#ffd86b", "#140e08eb", 56),
            (t_e3, t_e4, "ANNE BONNY", 0, 430, "#68d8ff", "#08121aeb", 56),
            (t_e4, t_cap, "ACT V: AL CAPONE", 0, -430, "#ff9248", "#180b06eb", 60),
            (t_craft + 0.1, t_end, "Who's beating you first?", 0, 430, "#ffffff", "#140e08eb", 52),
        ]
        grade = {"contrast_delta": 0.07, "saturation_delta": 0.05, "temperature": 0.07, "vignette": 0.32}

    elif vid_id == "v4_meme_cozy":
        t_drop = L(0)["end"] + 0.55  # 0.55s dramatic dead silence right before drop!
        t_fire = L(1)["end"] + 0.10
        t_cap = tot_s - 2.35
        t_end = tot_s + 0.45
        shots = [
            (["meme_cozy_bait.mp4"], 0.0, t_drop, 0.0, False, None),
            (["pwr_vampire.mp4"], t_drop, t_drop + 2.8, 0.3, True, "shake_flash"),
            (["gp_battle_table.mp4"], t_drop + 2.8, t_fire, 2.2, True, "impact"),
            (["boss_capone.mp4", "map_prohibicia.mp4"], t_fire, t_cap, 0.1, True, "shake_flash"),
            (["lialo_logo_end.mp4"], t_cap, t_end, 0.0, False, "fade"),
        ]
        music_segments = [
            ("bgm_campaign_map.mp3", 0.0, L(0)["end"], 2.0),
            # 0.55s comedic DEAD AIR before drop!
            ("bgm_battle_intense.mp3", t_drop, t_end, 42.0),
        ]
        sfx = [
            (L(0)["end"] + 0.02, "sfx_comic_seal_crack.mp3", -2.5),
            (t_drop - 0.06, "sfx_power_vampire_master.mp3", -1.2),
            (t_fire - 0.05, "sfx_comic_wooden_slam.mp3", -1.5),
        ]
        texts = [
            (0.05, L(0)["end"] + 0.1, "\"Just a chill cozy card game\"", 0, 500, "#322216", "#fff8eaeb", 50),
            (t_drop, t_fire, "DAY 215:", 0, -460, "#ff5454", "#18080aeb", 64),
            (t_fire, t_cap, "FIGHTING AL CAPONE", 0, 440, "#ffd86b", "#180a08eb", 58),
            (t_cap, t_end, "Very cozy. 10/10.", 0, 430, "#ffffff", "#140e08eb", 54),
        ]
        grade = {"contrast_delta": 0.08, "saturation_delta": 0.06, "temperature": 0.05, "vignette": 0.26}

    else:  # v5_meme_scope_creep
        t_spiral = L(0)["end"] + 0.30
        t_109 = L(1)["end"] + 0.10
        t_15 = L(2)["end"] + 0.08
        t_22 = L(3)["end"] + 0.08
        t_cap = tot_s - 2.35  # sudden silence right before deadpan punchline!
        t_end = tot_s + 0.45
        shots = [
            (["meme_dev3am_hook.mp4"], 0.0, t_spiral, 0.0, False, None),
            (["lobby_02_maelstrom.mp4", "lobby_01_rose.mp4"], t_spiral, (t_spiral + t_109) * 0.5, 0.0, True, "glitch"),
            (["lobby_05_ouroboros.mp4", "lobby_04_clockwork.mp4"], (t_spiral + t_109) * 0.5, t_109, 0.0, True, "cross_zoom"),
            (["pwr_mirror.mp4"], t_109, t_15, 0.4, True, "shake_flash"),
            (["gp_comics_story.mp4"], t_15, t_22, 0.8, True, "impact"),
            (["boss_capone.mp4", "map_prohibicia.mp4"], t_22, t_cap, 0.2, True, "shake_flash"),
            (["lialo_logo_end.mp4"], t_cap, t_end, 0.0, False, None),
        ]
        music_segments = [
            ("bgm_lobby_znelka.mp3", t_spiral, L(4)["end"] + 0.08, 4.0),
            # Sudden cut to silence before "Scope creep? Never heard of her."!
        ]
        sfx = [
            (0.2, "sfx_relic_soul_bell.mp3", -5.0),
            (t_spiral - 0.04, "sfx_anim_combo_slam.mp3", -2.0),
            (t_109 - 0.04, "sfx_power_mirror_impact.mp3", -2.0),
            (t_15 - 0.04, "sfx_card_slam.mp3", -2.5),
            (t_22 - 0.04, "sfx_comic_wooden_slam.mp3", -1.5),
        ]
        texts = [
            (0.1, t_spiral - 0.15, "MY BRAIN AT 3 AM:", 0, 500, "#9ad4ff", "#0e131ceb", 54),
            (t_spiral, t_109, "109 MENU ANIMATIONS", 0, 420, "#ffd86b", "#140e08eb", 54),
            (t_109, t_15, "15 3D ULTIMATES", 0, 420, "#98e2ff", "#0a121ceb", 58),
            (t_15, t_22, "22 COMIC CUTSCENES", 0, 420, "#ffd86b", "#140e08eb", 54),
            (t_22, t_cap, "AL CAPONE BOSS", 0, 420, "#ff6858", "#1a090aeb", 60),
            (t_cap, t_end, "Scope creep? Never heard of her.", 0, 430, "#ffffff", "#120c08eb", 48),
        ]
        grade = {"contrast_delta": 0.07, "saturation_delta": 0.06, "temperature": 0.05, "vignette": 0.28}

    return {
        "vo_file": vo_file,
        "total_s": tot_s + 0.45,
        "shots": shots,
        "music": music_segments,
        "sfx": sfx,
        "texts": texts,
        "grade": grade,
    }


def populate_timeline(vid_id: str) -> str:
    edit_url = EDIT_URLS[vid_id]
    spec = build_spec(vid_id)
    tok = reset_timeline(edit_url)
    tot_f = f_of(spec["total_s"])

    # PASS 1: Place footage on V1, Voiceover on A1, Music on A2, SFX on A3, Adjustment clip, Audio Buses + Routing + Effects
    ops1: List[Dict[str, Any]] = []
    placed_meta: List[Tuple[bool, Optional[str], int]] = []
    cur_f = 0
    for clip_entry, s_t, e_t, src_off, punch, trans in spec["shots"]:
        clip_list = clip_entry if isinstance(clip_entry, list) else [clip_entry]
        seg_end_f = max(cur_f + 8, f_of(e_t))
        sub_idx = 0
        while cur_f < seg_end_f:
            clip_file = clip_list[sub_idx % len(clip_list)]
            clip_max = max(0.35, media_dur(clip_file) - 0.04)
            rem_f = seg_end_f - cur_f
            # Evenly slice multi-clip montages when more than 1 clip in list (avoid tiny <12f trailing slivers)
            n_left = max(1, len(clip_list) - sub_idx) if sub_idx < len(clip_list) else 1
            ideal_f = rem_f if n_left == 1 else max(18, rem_f // n_left)
            s0 = min(src_off if sub_idx == 0 else 0.0, max(0.0, clip_max - 0.35))
            avail_f = int((clip_max - s0) * FPS)
            take_f = min(rem_f, ideal_f, avail_f)
            if rem_f - take_f < 10 and take_f < avail_f:
                take_f = min(rem_f, avail_f)
            take_f = max(8, take_f)
            ops1.append({
                "op": "place_media",
                "asset": ASSET_MAP[clip_file],
                "track": "V1",
                "at_f": cur_f,
                "source_start_seconds": round(s0, 3),
                "source_end_seconds": round(s0 + take_f / float(FPS), 3),
                "mode": "overwrite",
                "linked_audio": False,
            })
            placed_meta.append((punch if sub_idx == 0 else False, trans if sub_idx == 0 else None, take_f))
            cur_f += take_f
            sub_idx += 1

    # If cur_f < tot_f, extend final frame via logo or hold
    vo_file = spec["vo_file"]
    vo_max = max(0.5, media_dur(vo_file) - 0.02)
    ops1.append({
        "op": "place_media",
        "asset": ASSET_MAP[vo_file],
        "track": "A1",
        "at_f": 0,
        "source_start_seconds": 0.0,
        "source_end_seconds": round(vo_max, 3),
        "mode": "overwrite",
        "linked_audio": False,
    })

    for m_file, m_s, m_e, m_off in spec["music"]:
        m_dur = max(0.25, m_e - m_s)
        m_max = media_dur(m_file) - 0.05
        ms0 = m_off % max(1.0, m_max - m_dur)
        ops1.append({
            "op": "place_media",
            "asset": ASSET_MAP[m_file],
            "track": "A2",
            "at_f": f_of(m_s),
            "source_start_seconds": round(ms0, 3),
            "source_end_seconds": round(min(m_max, ms0 + m_dur), 3),
            "mode": "overwrite",
            "linked_audio": False,
        })

    for sx_t, sx_file, _gain in spec["sfx"]:
        sx_max = min(3.5, max(0.25, media_dur(sx_file) - 0.02))
        ops1.append({
            "op": "place_media",
            "asset": ASSET_MAP[sx_file],
            "track": "A3",
            "at_f": max(0, f_of(sx_t)),
            "source_start_seconds": 0.0,
            "source_end_seconds": round(sx_max, 3),
            "mode": "overwrite",
            "linked_audio": False,
        })

    # Titles on V3 (clamp consecutive spans so none overlap -> all stay cleanly on V3)
    sorted_texts = sorted(spec["texts"], key=lambda item: float(item[0]))
    text_spans: List[Tuple[int, int, str, int, int, str, str, int]] = []
    for idx, (ts, te, txt, px, py, col, bg_col, fsz) in enumerate(sorted_texts):
        sf = f_of(ts)
        ef = max(sf + 6, f_of(te))
        if idx + 1 < len(sorted_texts):
            next_sf = f_of(sorted_texts[idx + 1][0])
            if ef >= next_sf:
                ef = max(sf + 6, next_sf - 1)
        text_spans.append((sf, ef, txt, px, py, col, bg_col, fsz))
        ops1.append({
            "op": "add_text",
            "track": "V3",
            "start_f": sf,
            "end_f": ef,
            "text": txt,
            "style": {
                "align": "center",
                "color": col,
                "background_color": bg_col,
                "font_size": fsz,
                "font_weight": 700,
                "stroke": True,
                "stroke_color": "#0e0906",
                "stroke_width": 4,
            },
        })

    # Adjustment layer over V1 + sidechain audio routing + voice EQ + music ducker
    ops1.append({"op": "add_adjustment", "track": "V1", "start_f": 0, "end_f": max(cur_f, tot_f), "name": "CinematicGrade"})
    ops1.append({"op": "set_sidechain_source", "timeline": "T1", "track": "A1"})
    ops1.append({"op": "set_audio_gain", "target": "A1", "gain_db": 0.0})
    ops1.append({"op": "set_audio_gain", "target": "A2", "gain_db": -6.5})
    ops1.append({"op": "set_audio_gain", "target": "A3", "gain_db": -2.5})
    ops1.append({"op": "add_audio_effect", "target": "A1", "target_kind": "track", "effect": "voice_eq"})
    ops1.append({"op": "add_audio_effect", "target": "A1", "target_kind": "track", "effect": "compressor"})
    ops1.append({"op": "add_audio_effect", "target": "A2", "target_kind": "track", "effect": "ducker"})

    r1 = apply_ops(edit_url, tok, ops1, f"{vid_id}_p1")
    tok = str(r1["state_token"])

    # PASS 2: Inspect created clip IDs & text clip IDs -> apply punch-in zoom lanes, transitions, grade & safe-zone positions
    clips_all = show_edit(edit_url, mode="collection", collection="clip").get("objects", [])
    v1_clips = sorted(
        [c for c in clips_all if c.get("properties", {}).get("track_id") == "V1" and c.get("clip_type") == "video"],
        key=lambda c: float(c.get("start_f", 0)),
    )
    text_clips = sorted(
        [c for c in clips_all if c.get("clip_type") == "text"],
        key=lambda c: float(c.get("start_f", 0)),
    )
    adj_clips = [c for c in clips_all if c.get("clip_type") == "adjustment"]

    ops2: List[Dict[str, Any]] = []
    # Safe-zone position for every text clip
    for idx, tc in enumerate(text_clips):
        if idx < len(text_spans):
            px, py = text_spans[idx][3], text_spans[idx][4]
            ops2.append({"op": "set_position", "clip": tc["id"], "x": px, "y": py})

    # Punch-in zoom keyframe lanes & transitions on V1 hero shots
    punch_clips: List[Tuple[str, float]] = []
    for idx, vc in enumerate(v1_clips):
        cid = vc["id"]
        if idx < len(placed_meta):
            punch, trans, clip_f = placed_meta[idx]
            if punch and clip_f >= 16:
                ops2.append({"op": "add_keyframe_lane", "parent": cid, "parent_kind": "video_clip", "property": "zoom_x", "default_value": 1.0})
                ops2.append({"op": "add_keyframe_lane", "parent": cid, "parent_kind": "video_clip", "property": "zoom_y", "default_value": 1.0})
                dur_sec = max(0.4, (float(vc["end_f"]) - float(vc["start_f"])) / float(FPS))
                punch_clips.append((cid, dur_sec))
            if trans and idx > 0 and trans != "fade" and clip_f >= 8 and placed_meta[idx - 1][2] >= 8:
                left_id = v1_clips[idx - 1]["id"]
                ops2.append({"op": "add_transition", "left_clip": left_id, "right_clip": cid, "type": trans, "in_f": 3, "out_f": 3})

    if adj_clips:
        ops2.append({"op": "edit_grade", "clip": adj_clips[0]["id"], "kind": "add", "name": "TavernLook"})

    # Tune ducker reduction on A2 audio effect
    afx_all = show_edit(edit_url, mode="collection", collection="audio_effect").get("objects", [])
    for ae in afx_all:
        if ae.get("properties", {}).get("effect") == "ducker":
            ops2.append({"op": "set_audio_effect_parameter", "effect": ae["id"], "parameter": "reduction", "value": 9.0})
            ops2.append({"op": "set_audio_effect_parameter", "effect": ae["id"], "parameter": "release", "value": 450.0})

    if ops2:
        r2 = apply_ops(edit_url, tok, ops2, f"{vid_id}_p2")
        tok = str(r2["state_token"])

    # PASS 3: Populate exact keyframe points on the new zoom lanes & apply TavernLook grade params
    lanes_all = show_edit(edit_url, mode="collection", collection="keyframe_lane").get("objects", [])
    if lanes_all:
        print(f"[{vid_id}] sample keyframe_lane:", json.dumps(lanes_all[0])[:240], flush=True)
    ops3: List[Dict[str, Any]] = []
    dur_by_clip = {cid: d for cid, d in punch_clips}
    for ln in lanes_all:
        props = ln.get("properties", {})
        pid = str(ln.get("parent") or props.get("parent") or ln.get("parent_id") or props.get("parent_id", ""))
        prop = str(ln.get("property") or props.get("property", ""))
        if pid in dur_by_clip and prop in ("zoom_x", "zoom_y"):
            d = dur_by_clip[pid]
            ops3.append({
                "op": "add_keyframes",
                "lane": ln["id"],
                "points": [
                    {"time_seconds": 0.0, "value": 1.07},
                    {"time_seconds": round(min(0.28, d * 0.35), 3), "value": 1.01},
                    {"time_seconds": round(max(0.32, d - 0.05), 3), "value": 1.06},
                ],
            })

    if adj_clips:
        adj_id = adj_clips[0]["id"]
        effs = show_edit(edit_url, mode="collection", collection="effect", parent_id=adj_id).get("objects", [])
        if effs:
            g_obj = effs[-1]
            print(f"[{vid_id}] sample grade effect:", json.dumps(g_obj)[:320], flush=True)
            gid = g_obj["id"]
            g_props = g_obj.get("properties", {})
            g_params = g_props.get("parameters", g_props)
            base_contrast = float(g_params.get("contrast", 0.5))
            base_saturation = float(g_params.get("saturation", 0.5))
            spec_grade = spec["grade"]
            grade_values = {
                "contrast": round(min(1.0, max(0.0, base_contrast + float(spec_grade["contrast_delta"]))), 3),
                "saturation": round(min(1.0, max(0.0, base_saturation + float(spec_grade["saturation_delta"]))), 3),
                "temperature": float(spec_grade["temperature"]),
                "vignette": float(spec_grade["vignette"]),
            }
            for p_name, p_val in grade_values.items():
                ops3.append({"op": "set_grade_parameter", "clip": adj_id, "grade": gid, "parameter": p_name, "value": p_val})

    if ops3:
        apply_ops(edit_url, tok, ops3, f"{vid_id}_p3")

    chk = run_cli(["edit", "check", edit_url, "--as", "lialo_editor", "--json"])
    print(f"OK TIMELINE {vid_id} ({edit_url}) check=", json.dumps(chk)[:240], flush=True)
    return edit_url


if __name__ == "__main__":
    import sys
    only = sys.argv[1] if len(sys.argv) > 1 else ""
    targets = [only] if only else list(EDIT_URLS.keys())
    for vid in targets:
        populate_timeline(vid)
