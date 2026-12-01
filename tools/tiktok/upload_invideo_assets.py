import json
import subprocess
from pathlib import Path
from typing import Dict, List

ROOT = Path("d:/downpour-godot")
ASSET_DIR = ROOT / "social_output" / "invideo_assets"
CLIPS_DIR = ASSET_DIR / "clips"
VO_DIR = ASSET_DIR / "voiceovers"
AUDIO_DIR = ROOT / "assets" / "audio"
MAP_PATH = ASSET_DIR / "invideo_asset_map.json"
PROJECT_STATE_PATH = ASSET_DIR / "project_state.json"
PROJECT_URL = "https://invideo.io/@arnot-431844/lialo-5-tiktok-videos-en"

ALL_FILES: List[Path] = [
    VO_DIR / "v1_uno_roguelike_vo.mp3",
    VO_DIR / "v2_power_cards_vo.mp3",
    VO_DIR / "v3_caesar_capone_vo.mp3",
    VO_DIR / "v4_meme_cozy_vo.mp3",
    VO_DIR / "v5_meme_scope_creep_vo.mp3",
    AUDIO_DIR / "bgm_battle_epic.mp3",
    AUDIO_DIR / "bgm_battle_intense.mp3",
    AUDIO_DIR / "bgm_lobby_znelka.mp3",
    AUDIO_DIR / "bgm_campaign_map.mp3",
    AUDIO_DIR / "sfx_power_vampire_master.mp3",
    AUDIO_DIR / "sfx_power_mirror_impact.mp3",
    AUDIO_DIR / "sfx_power_hex_impact.mp3",
    AUDIO_DIR / "sfx_power_plague_impact.mp3",
    AUDIO_DIR / "sfx_power_storm_impact.mp3",
    AUDIO_DIR / "sfx_bankai_ignite.mp3",
    AUDIO_DIR / "sfx_card_slam.mp3",
    AUDIO_DIR / "sfx_anim_combo_slam.mp3",
    AUDIO_DIR / "sfx_comic_wooden_slam.mp3",
    AUDIO_DIR / "sfx_comic_seal_crack.mp3",
    AUDIO_DIR / "sfx_relic_soul_bell.mp3",
    AUDIO_DIR / "sfx_win.mp3",
    CLIPS_DIR / "gp_battle_table.mp4",
    CLIPS_DIR / "gp_comics_story.mp4",
    CLIPS_DIR / "gp_relics_table.mp4",
    CLIPS_DIR / "meme_cozy_bait.mp4",
    CLIPS_DIR / "meme_dev3am_hook.mp4",
    CLIPS_DIR / "lialo_logo_end.mp4",
    CLIPS_DIR / "pwr_vampire.mp4",
    CLIPS_DIR / "pwr_mirror.mp4",
    CLIPS_DIR / "pwr_hex.mp4",
    CLIPS_DIR / "pwr_storm.mp4",
    CLIPS_DIR / "pwr_plague.mp4",
    CLIPS_DIR / "pwr_jester.mp4",
    CLIPS_DIR / "boss_theodoric.mp4",
    CLIPS_DIR / "boss_ramesses.mp4",
    CLIPS_DIR / "boss_caesar.mp4",
    CLIPS_DIR / "boss_charles.mp4",
    CLIPS_DIR / "boss_anne.mp4",
    CLIPS_DIR / "boss_capone.mp4",
    CLIPS_DIR / "map_antika.mp4",
    CLIPS_DIR / "map_rim.mp4",
    CLIPS_DIR / "map_stredovek.mp4",
    CLIPS_DIR / "map_objavy.mp4",
    CLIPS_DIR / "map_prohibicia.mp4",
    CLIPS_DIR / "lobby_01_rose.mp4",
    CLIPS_DIR / "lobby_02_maelstrom.mp4",
    CLIPS_DIR / "lobby_04_clockwork.mp4",
    CLIPS_DIR / "lobby_05_ouroboros.mp4",
]


def sync_from_project_state(asset_map: Dict[str, str]) -> None:
    if not PROJECT_STATE_PATH.exists():
        return
    txt = PROJECT_STATE_PATH.read_bytes().decode("utf-16", errors="replace")
    d = json.loads(txt)
    for th in d.get("pages", [{}])[0].get("threads", []):
        hd = str(th.get("heading", ""))
        seqs = th.get("sequences", [])
        if not seqs:
            continue
        url = str(seqs[0].get("url", ""))
        if not url:
            continue
        for p in ALL_FILES:
            if p.name in hd or p.stem in hd:
                asset_map[p.name] = url


def upload_chunk(files: List[Path], asset_map: Dict[str, str]) -> None:
    if not files:
        return
    cmd = ["invideo", "asset", "upload", PROJECT_URL, "--as", "lialo_editor", "--json"] + [str(p) for p in files]
    proc = subprocess.run(cmd, capture_output=True, text=True)
    if proc.returncode != 0:
        raise RuntimeError(f"Upload failed: {proc.stderr}\n{proc.stdout}")
    urls: List[str] = []
    for line in proc.stdout.splitlines():
        line = line.strip()
        if line.startswith("{"):
            obj = json.loads(line)
            if "url" in obj:
                urls.append(str(obj["url"]))
    if len(urls) != len(files):
        raise RuntimeError(f"Expected {len(files)} URLs, got {len(urls)}: {proc.stdout}")
    for p, u in zip(files, urls):
        asset_map[p.name] = u
        print(f"Uploaded {p.name} -> {u}", flush=True)


if __name__ == "__main__":
    asset_map: Dict[str, str] = {}
    if MAP_PATH.exists():
        asset_map.update(json.loads(MAP_PATH.read_text(encoding="utf-8")))
    sync_from_project_state(asset_map)
    MAP_PATH.write_text(json.dumps(asset_map, indent=2), encoding="utf-8")
    pending = [p for p in ALL_FILES if p.name not in asset_map]
    print(f"Already in invideo: {len(asset_map)}, pending: {len(pending)}", flush=True)
    for i in range(0, len(pending), 4):
        chunk = pending[i : i + 4]
        upload_chunk(chunk, asset_map)
        MAP_PATH.write_text(json.dumps(asset_map, indent=2), encoding="utf-8")
    print("ALL UPLOADED! Total assets:", len(asset_map), flush=True)
