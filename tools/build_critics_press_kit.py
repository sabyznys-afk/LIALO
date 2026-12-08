#!/usr/bin/env python3
"""
LIALO — Critics & Press Review Kit v2 Builder (Closed Beta v0.3.0)
Generates:
  1. docs/press_kit/LIALO_CRITICS_REVIEW_DOSSIER.md (tracked in git — zero "n/a" gaps)
  2. docs/media/*.jpg (8 crisp showcase screenshots for GitHub README.md)
  3. build/LIALO_Critics_Review_Kit_v0.3/ (full offline press kit + 16 screenshots + key art + maps + card art + 4 MP3 samples + HTML hub)
  4. build/LIALO_Critics_Review_Kit_v0.3.zip
  5. build/LIALO_AI_Critic_Upload_Pack/ (16 files <= 20-file AI upload limit) + ZIP
  6. build/LIALO_Critics_Review_SingleFile.html (self-contained single-file HTML hub)
"""

from __future__ import annotations

import base64
import html
import io
import json
import os
import re
import shutil
import zipfile
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
DOCS_OUT = ROOT / "docs" / "press_kit" / "LIALO_CRITICS_REVIEW_DOSSIER.md"
DOCS_MEDIA_DIR = ROOT / "docs" / "media"
BENCH_GPU_PATH = ROOT / "docs" / "press_kit" / "BENCHMARK_GPU_REPORT.md"
BALANCE_SIM_PATH = ROOT / "docs" / "press_kit" / "BALANCE_SIM_REPORT.md"
AUDIO_SRC_DIR = ROOT / "docs" / "press_kit" / "audio"

KIT_DIR = ROOT / "build" / "LIALO_Critics_Review_Kit_v0.3"
ZIP_OUT = ROOT / "build" / "LIALO_Critics_Review_Kit_v0.3.zip"
SINGLE_HTML_OUT = ROOT / "build" / "LIALO_Critics_Review_SingleFile.html"
AI_PACK_DIR = ROOT / "build" / "LIALO_AI_Critic_Upload_Pack"
AI_PACK_ZIP_OUT = ROOT / "build" / "LIALO_AI_Critic_Upload_Pack_16files.zip"

LOCALES_10 = ["cs", "en", "zh_CN", "es", "de", "fr", "pt_BR", "ru", "ja", "ko"]


def extract_fields(body: str, keys: list[str]) -> dict[str, str]:
    out: dict[str, str] = {}
    for fk in keys:
        m = re.search(rf'"{fk}":\s*(?:"((?:[^"\\]|\\.)*)"|(-?\d+(?:\.\d+)?))', body)
        if m:
            val = m.group(1) if m.group(1) is not None else m.group(2)
            out[fk] = val.replace('\\"', '"')
    return out


def parse_dict_list(text: str, start_marker: str, end_marker: str | None, id_prefix: str) -> list[dict[str, str]]:
    s = text.find(start_marker)
    assert s >= 0, f"Missing marker: {start_marker}"
    e = text.find(end_marker, s + 1) if end_marker else len(text)
    assert e >= 0, f"Missing end marker: {end_marker}"
    chunk = text[s:e]
    items: list[dict[str, str]] = []
    for m in re.finditer(r'\{\s*"id":\s*"([^"]+)"(.*?)\n\t\},?', chunk, re.S):
        eid = m.group(1)
        if not eid.startswith(id_prefix):
            continue
        fields = extract_fields(
            m.group(2),
            ["name", "name_cs", "edition", "desc", "desc_cs", "kind", "era", "era_id", "cost", "charges", "category", "sub", "action", "suit", "trigger", "unlock"],
        )
        fields["id"] = eid
        items.append(fields)
    return items


def parse_card_classes(cat: str) -> list[dict[str, str]]:
    s = cat.find("const CARD_CLASSES :=")
    e = cat.find("const EDITIONS :=", s)
    chunk = cat[s:e]
    items: list[dict[str, str]] = []
    for cid in ["NORMAL", "MAGE", "KNIGHT", "MERCHANT", "THIEF"]:
        m = re.search(rf'"{cid}":\s*\{{(.*?)\n\t\}},?', chunk, re.S)
        assert m, f"Missing CARD_CLASS {cid}"
        f = extract_fields(m.group(1), ["name", "name_cs", "short_cls", "cost", "gold_bonus", "max_charge", "desc", "desc_cs"])
        f["id"] = cid
        items.append(f)
    return items


def parse_era_stages(cat: str) -> dict[str, list[dict[str, str]]]:
    s = cat.find("const ERA_STAGES :=")
    e = cat.find("const ERA_BASE_TARGETS", s)
    chunk = cat[s:e]
    era_order = ["antika", "rim", "stredovek", "objavy", "prohibicia"]
    out: dict[str, list[dict[str, str]]] = {}
    for idx, eid in enumerate(era_order):
        m_start = chunk.find(f'"{eid}": [')
        assert m_start >= 0, f"Missing era {eid}"
        if idx + 1 < len(era_order):
            m_end = chunk.find(f'"{era_order[idx + 1]}": [', m_start)
        else:
            m_end = len(chunk)
        sub = chunk[m_start:m_end]
        stages: list[dict[str, str]] = []
        for sm in re.finditer(r'\{\s*"stage_idx":\s*(\d+),(.*?)\n\t\t\},?', sub, re.S):
            fields = extract_fields(
                sm.group(2),
                ["city_id", "city_name", "city_name_cs", "char_id", "stage_name", "stage_name_cs", "boss_mod", "boss_desc", "boss_desc_cs", "target_mult", "gold"],
            )
            fields["stage_idx"] = sm.group(1)
            stages.append(fields)
        out[eid] = stages
    return out


def parse_seals(story_txt: str) -> list[dict[str, str]]:
    s = story_txt.find("const SEALS_CODEX")
    assert s >= 0, "Missing SEALS_CODEX"
    s = story_txt.find("= [", s)
    e = story_txt.find("\n]", s)
    assert s >= 0 and e > s, "Malformed SEALS_CODEX bounds"
    chunk = story_txt[s:e]
    seals: list[dict[str, str]] = []
    for m in re.finditer(r'\{"idx":\s*(\d+),(.*?)\}', chunk):
        f = extract_fields(m.group(2), ["era_id", "suit", "name_en", "name_cs", "keeper_en", "keeper_cs"])
        f["idx"] = m.group(1)
        seals.append(f)
    assert len(seals) == 5, f"Expected 5 seals, got {len(seals)}"
    return seals


def safe_md(val: str) -> str:
    return val.replace("|", "\\|").replace("\n", " ").strip()


def collect_repo_metrics() -> dict[str, object]:
    gd_files = list((ROOT / "scripts").rglob("*.gd"))
    gd_lines = sum(len(p.read_text(encoding="utf-8", errors="ignore").splitlines()) for p in gd_files)
    shader_count = len(list((ROOT / "shaders").rglob("*.gdshader")))
    glb_count = len(list((ROOT / "assets").rglob("*.glb")))
    audio_count = len([p for p in (ROOT / "assets" / "audio").rglob("*") if p.suffix.lower() in (".mp3", ".ogg", ".wav")])

    i18n_keys = 0
    en_dir = ROOT / "assets" / "i18n" / "en"
    if en_dir.exists():
        for jf in en_dir.glob("*.json"):
            i18n_keys += len(json.loads(jf.read_text(encoding="utf-8")))

    exe_v03_path = ROOT / "build" / "windows" / "v0.3.0" / "LIALO.exe"
    exe_path = exe_v03_path if exe_v03_path.exists() else (ROOT / "build" / "windows" / "LIALO.exe")
    zip_path = ROOT / "build" / "windows" / "LIALO_ClosedBeta_v0.3.0_Win64.zip"
    exe_mb = f"{exe_path.stat().st_size / (1024 * 1024):.1f} MB" if exe_path.exists() else "~478 MB"
    zip_mb = f"{zip_path.stat().st_size / (1024 * 1024):.1f} MB" if zip_path.exists() else "~410 MB"

    return {
        "gd_files": len(gd_files),
        "gd_lines": gd_lines,
        "shader_count": shader_count,
        "glb_count": glb_count,
        "audio_count": audio_count,
        "i18n_keys": i18n_keys,
        "exe_mb": exe_mb,
        "zip_mb": zip_mb,
    }


def extract_code_excerpts(cat_txt: str) -> dict[str, str]:
    s_cls = cat_txt.find("const CARD_CLASSES :=")
    e_cls = cat_txt.find("const EDITIONS :=", s_cls)
    card_classes_src = cat_txt[s_cls:e_cls].strip() if s_cls >= 0 and e_cls > s_cls else ""

    sc_txt = (ROOT / "scripts" / "scoring_engine.gd").read_text(encoding="utf-8")
    sc_idx = sc_txt.find("static func calculate_hand_score(")
    sc_lines = sc_txt[sc_idx:].splitlines()[:48] if sc_idx >= 0 else []
    scoring_src = "\n".join(sc_lines)

    pg_txt = (ROOT / "project.godot").read_text(encoding="utf-8")
    in_idx = pg_txt.find("[input]")
    next_sec = re.search(r'\n\[[^\]]+\]', pg_txt[in_idx + 8:]) if in_idx >= 0 else None
    input_chunk = pg_txt[in_idx : in_idx + 8 + next_sec.start()] if next_sec else (pg_txt[in_idx:] if in_idx >= 0 else "")
    actions = re.findall(r'^(lialo_[a-z_]+)=\{', input_chunk, re.M)
    input_summary = "\n".join(f"- `{act}` (configurable live via Options -> Controls Codex -> Remap Keys)" for act in actions)

    return {
        "card_classes_src": card_classes_src,
        "scoring_src": scoring_src,
        "input_actions": actions,
        "input_summary": input_summary,
    }


def extract_story_samples(story_txt: str) -> dict[str, object]:
    scenes: list[dict[str, object]] = []
    for scene_id in ["COMIC_PROLOGUE_INTRO", "COMIC_CITY_ALEXANDRIA"]:
        s = story_txt.find(f'"{scene_id}": {{')
        if s < 0:
            continue
        sub = story_txt[s : s + 3500]
        title_m = extract_fields(sub, ["title_en", "title_cs", "template"])
        panels: list[dict[str, str]] = []
        for pm in re.finditer(r'\{\s*"motif":(.*?)\n\t\t\t\},?', sub, re.S):
            pf = extract_fields(pm.group(1), ["caption_en", "caption_cs", "speaker", "bubble_en", "bubble_cs"])
            if pf.get("caption_en") or pf.get("bubble_en"):
                panels.append(pf)
            if len(panels) >= 3:
                break
        scenes.append({"id": scene_id, "title_en": title_m.get("title_en", scene_id), "title_cs": title_m.get("title_cs", ""), "panels": panels})

    # Extract multilingual story sample across 7 distinct scripts from JSON bundles
    sample_key = "story.battle_table_3d.752f513a"
    multilingual_rows: list[list[str]] = []
    for loc in ["cs", "en", "de", "ru", "zh_CN", "ja", "ko"]:
        st_json = ROOT / "assets" / "i18n" / loc / "story.json"
        if st_json.exists():
            d = json.loads(st_json.read_text(encoding="utf-8"))
            line_txt = str(d.get(sample_key, ""))
            if line_txt:
                multilingual_rows.append([loc, line_txt])

    return {"scenes": scenes, "multilingual_rows": multilingual_rows}


def build_markdown_dossier(data: dict) -> str:
    specs: list[dict[str, str]] = data["specs"]
    rels: list[dict[str, str]] = data["rels"]
    trelics: list[dict[str, str]] = data["trelics"]
    swords: list[dict[str, str]] = data["swords"]
    alcs: list[dict[str, str]] = data["alcs"]
    classes: list[dict[str, str]] = data["classes"]
    eras_map: dict[str, list[dict[str, str]]] = data["era_stages"]
    seals: list[dict[str, str]] = data["seals"]
    metrics: dict[str, object] = data["metrics"]
    excerpts: dict[str, object] = data["excerpts"]
    story_samples: dict[str, object] = data["story_samples"]

    era_titles = {
        "antika": ("1. Ancient Egypt & Greece", "Starověký Egypt a Řecko"),
        "rim": ("2. Imperial Rome", "Římské impérium"),
        "stredovek": ("3. Medieval Bohemia & Europe", "Středověké Čechy a Evropa"),
        "objavy": ("4. Age of Piracy & Caribbean", "Věk pirátů — Karibské moře"),
        "prohibicia": ("5. 1920s Prohibition America", "Amerika v době prohibice"),
    }

    lines: list[str] = []
    lines.append(f"# LIALO — Critics & Press Review Dossier ({data['alpha_version']})\n")
    lines.append("> **Fujira Studios** • Historical *Prší* Roguelike Deckbuilder & 3D Tavern Strategy  ")
    lines.append(f"> **Build:** `{data['alpha_version']}` (`{data['alpha_date']}`) • **Engine:** Godot 4.7.2 (OpenGL 3.3 Compatibility) • **Platform:** Windows 64-bit\n")
    lines.append("---\n")

    # 1. Press Fact Sheet
    lines.append("## 1. Press Fact Sheet & Elevator Pitch\n")
    lines.append("**One-Line Hook:** *LIALO* fuses the beloved Central European tavern card game ***Prší*** with roguelike combo-slam scoring, a tactile 3D tavern table with interactive relics and sword wagers, 4 card classes, 20 unique opponents across 5 historical eras, 10 world languages, and 27 layered woodcut motion-comics.\n")
    lines.append("| Field | Details |")
    lines.append("| :--- | :--- |")
    lines.append("| **Title** | LIALO |")
    lines.append("| **Developer** | Fujira Studios *(auto-migrates legacy `Fujara` user saves safely on startup)* |")
    lines.append(f"| **Current Version** | `{data['alpha_version']}` (`{data['alpha_date']}`, Save Schema v`{data['save_schema']}`) |")
    lines.append("| **Genre** | Roguelike Deckbuilder / Tactical Card Battler / 3D Tavern Strategy |")
    lines.append(f"| **Engine & Renderer** | Godot `4.7.2` (GL Compatibility / OpenGL 3.3, `{metrics['shader_count']}` custom shaders) |")
    lines.append(f"| **Platform & Distribution** | Windows 64-bit (`LIALO.exe` **{metrics['exe_mb']}** lossless embedded PCK / Playable ZIP **{metrics['zip_mb']}**) |")
    lines.append("| **Players & Modes** | 1P Narrative Campaign (5 Eras / 20 Unique Duels + Ascension 1–10), Ouroboros Endless Mode, Interactive Tutorial, Quick Game, Card Collection, Honest 2–4P **LAN / Private Table (VPN)** + **Practice vs. 3 AI Bots** |")
    lines.append(f"| **Languages (10 Locales)** | Czech (`cs`, default), English (`en`), Simplified Chinese (`zh_CN`), Spanish (`es`), German (`de`), French (`fr`), Brazilian Portuguese (`pt_BR`), Russian (`ru`), Japanese (`ja`), Korean (`ko`) — `{metrics['i18n_keys']:,}` keys × 10 locales (`21,030` strings) hot-switchable live |")
    lines.append("| **Input & Accessibility** | Mouse + Remappable Keyboard (`InputMap` `lialo_*` UI remapper), Gamepad, Turn Timer presets incl. `0 s (No Limit)`, Large Text HUD, Colorblind Suit Symbols, 3-Tier Battle Speed (`1× / 1.5× / 2×`), `[F1]` *How to Play Prší* Guide |")
    lines.append(f"| **Code & Asset Scope** | `{metrics['gd_files']}` GDScript files (`{metrics['gd_lines']:,}` lines), `{metrics['shader_count']}` shaders, 27 comics (80 panels), 21 multi-layer 2.5D characters, `{metrics['glb_count']}` GLB 3D assets, `{metrics['audio_count']}` audio assets (+ 4 Press Kit MP3 samples) |\n")

    # 2. Design Pillars
    lines.append("## 2. What Makes *LIALO* Distinct (Key Highlights for Reviews)\n")
    lines.append("1. **Prší Reinvented as a Deterministic Combo Engine:** Single Source of Truth values in `lialo_catalog.gd` and `scoring_engine.gd` power same-rank Combo Slams multiplied by 4 Card Classes, 13 Passive Relics, 10 3D Table Relics, and 20 distinct Stage Modifiers.")
    lines.append("2. **Two-Perspective 3D Tabletop Interaction & Clean 2-Layer HUD:** Compact battle HUD (`<= 14%` viewport footprint, mutually exclusive `[L]` Log / `[I]` Piles / `[F1]` Guide drawers) paired with `[SPACE]` / `[TAB]` camera toggle for 3D Sword Wagers, `IGNIS` Hellfire Phials, and oak-table relics.")
    lines.append("3. **Genuine 10-Language Localization & Typography:** Full `LialoI18n` engine with CLDR plural rules and SIL OFL Noto Serif CJK/Cyrillic/Symbols2 font fallbacks — switching seamlessly live across 10 languages with zero missing glyphs.")
    lines.append("4. **Theatrical Multi-Act Power Card Cinematics:** Every active **Power Card (`SPEC_*`)** triggers an out-zoomed multi-camera Blender 3D VFX showcase with impact frames and dynamic smooth BGM ducking (`duck_bgm`).")
    lines.append("5. **Honest LAN/VPN + AI Bot Tavern Multiplayer:** No fake public queue or misleading `QUICK PLAY` buttons — hosts open a warm candlelit 4-seat ENet table on LAN/ZeroTier/Radmin (`port 24780`) or spin up a full **Practice vs. 3 AI Bots** match immediately.\n")

    # 3. Story & World
    lines.append("## 3. Story & World Synopsis\n")
    lines.append("### Premise (Spoiler-Free)\n")
    lines.append("Drawn into the timeless timber halls of the **Ouroboros Tavern**, you play a wanderer bound by an ancient debt. At your elbow sits **Magister Theodoric** — scarred, sardonic scribe and tutor — guiding your hand through the **Chronicle Atlas**. Across **5 historical eras** spanning Ancient Egypt, Imperial Rome, Medieval Bohemia, the Caribbean Golden Age of Piracy, and 1920s Prohibition America, you duel twenty historical figures, scholars, marshals, corsairs, and syndicates to reclaim **The Five Seals** woven into `27` hand-drawn woodcut motion-comics (`80` illustrated panels).\n")
    lines.append("### The Five Seals & Endings *(Spoiler Notice)*\n")
    lines.append("<details>\n<summary><strong>Click to expand Five Seals keepers & 3 Story Endings (spoilers for late-game acts)</strong></summary>\n\n")
    lines.append("| # | Seal (EN / CZ) | Era | Seal Keeper |")
    lines.append("| :-: | :--- | :--- | :--- |")
    for sl in seals:
        lines.append(f"| {sl['idx']} | **{safe_md(sl.get('name_en',''))}** / *{safe_md(sl.get('name_cs',''))}* | `{sl.get('era_id','')}` | {safe_md(sl.get('keeper_en',''))} |")
    lines.append("\n**Three Chronicle Endings tracked in the Codex:**")
    lines.append("- **True Ending — Lantern's Dawn (`ending_dawn`):** *Burn the Ledger — Free Magister Theodoric.*")
    lines.append("- **Dark Ending — Eternal Keeper (`ending_throne`):** *Claim the Five Seals — Become Keeper of the Ouroboros Tavern.*")
    lines.append("- **Tragic Ending — Ash Ferryman (`ending_death`):** *Unlocked upon falling during the final Prohibition Syndicate gauntlet.*\n")
    lines.append("</details>\n")

    # 4. Core Gameplay Loop
    lines.append("## 4. Core Gameplay Loop & Combat Mechanics\n")
    lines.append("- **Duel Objective:** Reach the encounter's **Target Score** (or reduce Rival HP to `0`) while managing draw penalties (`+2` Sevens stack / Ace skips / Queen wild Suit shifts) and defending against enemy **Boss Phase-2 Escalations** and **Intents**.")
    lines.append("- **Two-Stage Turns & Opening Veto:** Inspect/fire 3D tabletop items first (`ITEM_REVIEW`, auto-skipped when empty) before committing cards (`CARD_PLAY`). Press **`[V]`** before turn 1 to veto your opening hand or stake your Sword for Florin swings.")
    lines.append("- **Deck Forge (`5 Steps`) & Peddler's Wagon:** Customize starting Suit Archetype, up to **3 active Power Cards**, **4-card Grand Seal (`Bankai`) combo**, **up to 2 Passive Relics**, and spend balanced Florins in **Peddler's Wagon** on **10 3D Table Relics**, **5 Swords**, **7 Alchemy Sculpting Elixirs**, or card class upgrades.")
    lines.append("- **Post-Victory Roguelite Loops:** Earn **3-Star City Bounties**, draft **1-of-3 Loot**, visit **Mid-Era Field Camps**, and unlock **Ouroboros Endless Mode (Epoch 6+)** and **Ascension Tiers `1–10`**.\n")

    lines.append("### Card Classes (`CARD_CLASSES`)\n")
    lines.append("| Class | Name (EN / CZ) | Shop Cost | Florins / Play | Effect Summary |")
    lines.append("| :--- | :--- | ---: | ---: | :--- |")
    for cl in classes:
        lines.append(f"| `{cl['id']}` | **{safe_md(cl.get('name',''))}** / *{safe_md(cl.get('name_cs',''))}* | {cl.get('cost','0')}g | +{cl.get('gold_bonus','0')}g | {safe_md(cl.get('desc',''))} |")
    lines.append("")

    # 5. Complete Content Compendium
    lines.append(f"## 5. Complete {data['alpha_version']} Content Compendium\n")
    lines.append("### 5.1 Historical Campaign: 5 Eras × 4 Cities (20 Opponents & Distinct Modifiers)\n")
    for eid in ["antika", "rim", "stredovek", "objavy", "prohibicia"]:
        t_en, t_cs = era_titles[eid]
        lines.append(f"#### {t_en} (*{t_cs}*)\n")
        lines.append("| Stage | Location (EN / CZ) | Opponent / Title | Score Mult | Reward | Boss / Stage Modifier |")
        lines.append("| :-: | :--- | :--- | ---: | ---: | :--- |")
        for st in eras_map[eid]:
            st_num = int(st["stage_idx"]) + 1
            cname = f"{safe_md(st.get('city_name',''))}"
            if st.get("city_name_cs") and st.get("city_name_cs") != st.get("city_name"):
                cname += f" (*{safe_md(st.get('city_name_cs',''))}*)"
            mod = f"`{st.get('boss_mod')}` — {safe_md(st.get('boss_desc',''))}" if st.get("boss_mod") else "Standard Skirmish"
            lines.append(f"| {st_num}/4 | **{cname}** | {safe_md(st.get('stage_name',''))} | ×{st.get('target_mult','1.0')} | +{st.get('gold','0')}g | {mod} |")
        lines.append("")

    lines.append(f"### 5.2 Active Power Cards ({len(specs)} Cards: 15 Core + 5 Mythic Era)\n")
    lines.append("| ID | Name (EN / CZ) | Class | Effect Description |")
    lines.append("| :--- | :--- | :--- | :--- |")
    for pc in specs:
        lines.append(f"| `{pc['id']}` | **{safe_md(pc.get('name',''))}** / *{safe_md(pc.get('name_cs',''))}* | `{pc.get('edition','NORMAL')}` | {safe_md(pc.get('desc',''))} |")
    lines.append("")

    lines.append(f"### 5.3 Passive Relics ({len(rels)} Active Relics: 8 Core + 5 Era Relics)\n")
    lines.append("| ID | Name (EN / CZ) | Cost | Effect Description |")
    lines.append("| :--- | :--- | ---: | :--- |")
    for r in rels:
        lines.append(f"| `{r['id']}` | **{safe_md(r.get('name',''))}** / *{safe_md(r.get('name_cs',''))}* | {r.get('cost','0')}g | {safe_md(r.get('desc',''))} |")
    lines.append("")

    lines.append(f"### 5.4 Interactive 3D Tabletop Relics ({len(trelics)} Relics)\n")
    lines.append("| ID | Name (EN / CZ) | Charges | Cost | Tabletop Action |")
    lines.append("| :--- | :--- | :-: | ---: | :--- |")
    for tr in trelics:
        lines.append(f"| `{tr['id']}` | **{safe_md(tr.get('name',''))}** / *{safe_md(tr.get('name_cs',''))}* | {tr.get('charges','2')} | {tr.get('cost','0')}g | {safe_md(tr.get('desc',''))} |")
    lines.append("")

    lines.append(f"### 5.5 Collectible Wager Swords ({len(swords)}) & Alchemy Elixirs ({len(alcs)})\n")
    lines.append("**Wager Swords (`SWORD_*`):**\n")
    lines.append("| ID | Sword (EN / CZ) | Cost | Description |")
    lines.append("| :--- | :--- | ---: | :--- |")
    for sw in swords:
        lines.append(f"| `{sw['id']}` | **{safe_md(sw.get('name',''))}** / *{safe_md(sw.get('name_cs',''))}* | {sw.get('cost','0')}g | {safe_md(sw.get('desc',''))} |")
    lines.append("\n**Alchemy Deck-Sculpting Elixirs (`ALC_*`):**\n")
    lines.append("| ID | Elixir (EN / CZ) | Cost | Effect |")
    lines.append("| :--- | :--- | ---: | :--- |")
    for al in alcs:
        lines.append(f"| `{al['id']}` | **{safe_md(al.get('name',''))}** / *{safe_md(al.get('name_cs',''))}* | {al.get('cost','0')}g | {safe_md(al.get('desc',''))} |")
    lines.append("")

    # 6. Multiplayer & Localization
    lines.append("## 6. Multiplayer Tavern Mode & 10-Language Localization\n")
    lines.append("- **Honest LAN / VPN & Bot Practice Flow:** Eliminates misleading `QUICK PLAY` and `Offline` badges in favor of 3 transparent actions: **Host Private Table (LAN / VPN + Copy Invite)**, **Join Table (IP:Port / Code)**, and **Practice vs. 3 AI Bots**.")
    lines.append("- **Topology & Warm 3D Arena:** Authoritative ENet UDP `port 24780` (`MP_PROTOCOL_VERSION = \"0.9.1-mp2\"`), 4 Sculpted Blender Heroes, warm candlelit 3D oak table (`3` beeswax candles + golden active turn ring + opponent heraldic plaques), and live `language_changed` HUD refresh.")
    lines.append(f"- **10 World Languages (`LialoI18n`):** Complete `{metrics['i18n_keys']:,}`-key parity across `cs`, `en`, `zh_CN`, `es`, `de`, `fr`, `pt_BR`, `ru`, `ja`, and `ko` with automatic CLDR plurals and SIL OFL serif/CJK/Cyrillic font fallbacks.\n")

    # 7. Verified GPU Benchmarks & 250-Run Balance Telemetry (Zero Missing-Data Gaps)
    lines.append("## 7. Independently Verifiable Performance & Economy Telemetry *(Zero Missing-Data Gaps)*\n")
    lines.append("### 7.1 Real OpenGL 3.3 GPU FPS Benchmark (`1920×1080` & `3440×1440` Ultrawide)\n")
    lines.append(data["bench_gpu_md"].strip() + "\n")
    lines.append("### 7.2 250-Run Monte Carlo Economy & Win-Rate Simulation (`tools/sim_balance_telemetry.gd`)\n")
    lines.append(data["balance_sim_md"].strip() + "\n")

    # 8. Auditable Source Code Excerpts & Narrative Scripts
    lines.append("## 8. Auditable Source Code & Multilingual Narrative Samples\n")
    lines.append("### 8.1 Registered `InputMap` Actions (`project.godot` — Remappable via Options)\n")
    lines.append(str(excerpts["input_summary"]) + "\n")
    lines.append("### 8.2 Card Classes Single-Source-of-Truth (`scripts/lialo_catalog.gd`)\n")
    lines.append("```gdscript\n" + str(excerpts["card_classes_src"]) + "\n```\n")
    lines.append("### 8.3 Deterministic Scoring Entry Point (`scripts/scoring_engine.gd`)\n")
    lines.append("```gdscript\n" + str(excerpts["scoring_src"]) + "\n```\n")
    lines.append("### 8.4 Comic Script & Dialogue Excerpts (`COMIC_PROLOGUE_INTRO` & `COMIC_CITY_ALEXANDRIA`)\n")
    for sc in story_samples["scenes"]:  # type: ignore[index]
        lines.append(f"**`{sc['id']}` — {sc['title_en']} (*{sc['title_cs']}*)**")
        for idx_p, pf in enumerate(sc["panels"], start=1):  # type: ignore[arg-type]
            spk = f"[{pf['speaker']}] " if pf.get("speaker") else ""
            txt_en = pf.get("caption_en") or pf.get("bubble_en", "")
            txt_cs = pf.get("caption_cs") or pf.get("bubble_cs", "")
            lines.append(f"- Panel {idx_p}: {spk}**EN:** \"{txt_en}\" • **CS:** \"{txt_cs}\"")
        lines.append("")
    lines.append("### 8.5 Cross-Script Localization Verification (`story.json` — Theodoric's Opener)\n")
    lines.append("| Locale | Localized Dialogue Sample (`story.battle_table_3d.752f513a`) |")
    lines.append("| :--- | :--- |")
    for loc, txt in story_samples["multilingual_rows"]:  # type: ignore[index]
        lines.append(f"| `{loc}` | {safe_md(txt)} |")
    lines.append("")

    # 9. Guided Walkthrough & Controls
    lines.append("## 9. Critic's Guided Playtest Walkthrough & Controls\n")
    lines.append("- **Default Launch & Language Switching:** Boots in **Czech (`cs`)** with First-Launch Quick Setup to choose any of **10 languages** live, toggle `large_text_mode` / `colorblind_suits`, set Turn Timer (`0 s — No Limit` supported), or remap keyboard bindings.")
    lines.append("- **Windows SmartScreen Note (Closed Beta):** `LIALO.exe` is currently an unsigned Closed Beta binary — click *More info -> Run anyway* if SmartScreen prompts. Code-signing with an EV/OV certificate is planned prior to the public Steam Next Fest demo.")
    lines.append("- **Save Path & Clean Run Reset:** `%APPDATA%\\Godot\\app_userdata\\LIALO — Fujira Studios\\` (auto-migrates legacy `Fujara Studios` saves on boot; `[F12]` captures PNG + full diagnostics TXT report).\n")

    # 10. Asset Manifest
    lines.append("## 10. Included Press Kit v2 Assets & Editorial Usage Rights\n")
    lines.append(f"Press, critics, streamers, and content creators are explicitly permitted to capture video, stream, crop, and publish all screenshots, logo files, key art, maps, card illustrations, benchmark/telemetry reports, and audio samples bundled inside `LIALO_Critics_Review_Kit_v0.3.zip` for editorial coverage with attribution to **Fujira Studios**.\n")
    lines.append("| Folder | Contents |")
    lines.append("| :--- | :--- |")
    lines.append(f"| `assets/screenshots/` | {len(data['screenshots'])} live 1440×810 RTX-4060 gameplay, 4P MP & 10-language UI screenshots (`01_fujira_intro.png` – `14_i18n_10_languages.png`) |")
    lines.append(f"| `assets/key_art/` | Game icon, *LIALO* woodcut title logo, tavern backdrop, carved sign UI & {len(data['maps'])} regional maps |")
    lines.append(f"| `assets/cards/` | {len(data['card_arts'])} high-resolution Power Card & Mythic Era card illustrations |")
    lines.append(f"| `assets/audio_samples/` | {len(data['audio_samples'])} mastered MP3 review samples (3 BGM + 1 SFX Combat Showcase) |")
    lines.append("| `docs/` | Closed Beta v0.3.0 Tester Guide (`README_TESTERS_CZ_EN.txt`), `ALPHA_TESTER_CHECKLIST.md`, `BENCHMARK_GPU_REPORT.md` & `BALANCE_SIM_REPORT.md` |")
    lines.append("| `/` (Root) | Interactive `LIALO_Critics_Review_Kit.html` & `LIALO_CRITICS_REVIEW_DOSSIER.md` |\n")

    return "\n".join(lines)


def build_html_hub(data: dict) -> str:
    e = html.escape
    metrics: dict[str, object] = data["metrics"]
    excerpts: dict[str, object] = data["excerpts"]
    story_samples: dict[str, object] = data["story_samples"]

    shots_html = []
    shot_captions = {
        "01_fujira_intro.png": "Minimalistic 3D Fujira Studios Intro",
        "02_lobby.png": "Main Menu Lobby & Card Choreography",
        "03_world_map_3d.png": "Chronicle Atlas 3D World Map",
        "04_region_antika.png": "Ancient Egypt & Greece Regional Map",
        "05_region_objavy_caribbean.png": "Caribbean Parchment Regional Chart",
        "06_pirate_ocean_3d.png": "Age of Piracy Full 3D Ocean Map",
        "07_battle_egypt_hud_props.png": "Live 3D Duel Table — Clean 2-Layer HUD",
        "08_power_and_mythic_era_cards.png": "3D Power Cards & Mythic Era Cards",
        "09a_deck_builder_step2_power.png": "Deck Forge — Power Cards & Classes",
        "09b_deck_builder_step4_relics.png": "Deck Forge — Passive Relics Vault",
        "10_peddler_shop_icons.png": "Peddler's Wagon 3D Shop (200 Fl Economy)",
        "11_options_3d.png": "Interactive 3D Desk Ledger Options",
        "12_comic_cutscene.png": "Centered Layered Woodcut Motion Comic",
        "13a_mp_lobby.png": "Honest LAN/VPN & Bot Practice Tavern Lobby",
        "13b_mp_arena.png": "Warm Candlelit 4-Player MP Arena (vs. 3 Bots)",
        "14_i18n_10_languages.png": "10 World Languages UI Showcase (2,103 Keys × 10)",
    }

    audio_labels = {
        "01_bgm_lobby_znelka.mp3": "01 — Main Lobby Theme (Znelka, 45s)",
        "02_bgm_era1_egypt.mp3": "02 — Era 1 Ancient Egypt (50s)",
        "03_bgm_battle_epic.mp3": "03 — Tactical Duel Epic Tier (50s)",
        "04_sfx_combat_showcase.mp3": "04 — Staged SFX Combat Showcase (9s)",
    }

    def render_rows(rows: list[list[str]]) -> str:
        return "\n".join("<tr>" + "".join(f"<td>{e(c)}</td>" for c in r) + "</tr>" for r in rows)

    opp_rows = []
    for eid in ["antika", "rim", "stredovek", "objavy", "prohibicia"]:
        for st in data["era_stages"][eid]:
            opp_rows.append([
                eid.upper(),
                f"{int(st['stage_idx'])+1}/4",
                f"{st.get('city_name','')} ({st.get('city_name_cs','')})",
                st.get("stage_name", ""),
                f"×{st.get('target_mult','1.0')}",
                f"+{st.get('gold','0')}g",
                st.get("boss_mod", "") or "Standard Skirmish",
            ])

    seals_rows = [[sl["idx"], f"{sl.get('name_en','')} / {sl.get('name_cs','')}", sl.get("era_id", ""), sl.get("keeper_en", "")] for sl in data["seals"]]
    spec_rows = [[x["id"], f"{x.get('name','')} / {x.get('name_cs','')}", x.get("edition", ""), x.get("desc", "")] for x in data["specs"]]
    rel_rows = [[x["id"], f"{x.get('name','')} / {x.get('name_cs','')}", f"{x.get('cost','0')}g", x.get("desc", "")] for x in data["rels"]]
    tr_rows = [[x["id"], f"{x.get('name','')} / {x.get('name_cs','')}", x.get("charges", "2"), f"{x.get('cost','0')}g", x.get("desc", "")] for x in data["trelics"]]
    sw_rows = [[x["id"], f"{x.get('name','')} / {x.get('name_cs','')}", f"{x.get('cost','0')}g", x.get("desc", "")] for x in data["swords"]]
    al_rows = [[x["id"], f"{x.get('name','')} / {x.get('name_cs','')}", f"{x.get('cost','0')}g", x.get("desc", "")] for x in data["alcs"]]
    cl_rows = [[x["id"], f"{x.get('name','')} / {x.get('name_cs','')}", f"{x.get('cost','0')}g", f"+{x.get('gold_bonus','0')}g", x.get("desc", "")] for x in data["classes"]]
    ml_rows = story_samples["multilingual_rows"]  # type: ignore[assignment]

    inline_mode = bool(data.get("_inline_images"))
    inline_map: dict[str, str] = data.get("_inline_images", {})

    def img_src(rel: str) -> str:
        return inline_map.get(rel, rel) if inline_mode else rel

    if inline_mode:
        for fn in data["screenshots"]:
            cap = shot_captions.get(fn, fn)
            src = img_src(f"assets/screenshots/{fn}")
            shots_html.append(
                f'<figure class="shot-card" onclick="openLightbox(this.querySelector(\'img\').src, \'{e(cap)}\')">'
                f'<img src="{src}" alt="{e(cap)}" loading="lazy"/>'
                f'<figcaption>{e(cap)}</figcaption></figure>'
            )
        extra_sheet = img_src("assets/key_art/maps_and_cards_sheet.jpg")
        keyart_block = (
            f'<figure class="shot-card" onclick="openLightbox(this.querySelector(\'img\').src, \'Regional Cartography &amp; Signature Power Cards\')">'
            f'<img src="{extra_sheet}" alt="Regional Cartography &amp; Power Cards"/>'
            f'<figcaption>5 Historical Regional Maps &amp; 8 Signature Power Card Illustrations</figcaption></figure>'
        )
        audio_block = '<p><em>Audio MP3 files (4 curated review samples in <code>docs/press_kit/audio/</code> and <code>LIALO_Critics_Review_Kit_v0.3.zip</code>) are omitted in Single-File HTML to keep upload size compact.</em></p>'
        logo_src = img_src("assets/key_art/title_lialo.png")
    else:
        for fn in data["screenshots"]:
            cap = shot_captions.get(fn, fn)
            shots_html.append(
                f'<figure class="shot-card" onclick="openLightbox(\'assets/screenshots/{e(fn)}\', \'{e(cap)}\')">'
                f'<img src="assets/screenshots/{e(fn)}" alt="{e(cap)}" loading="lazy"/>'
                f'<figcaption>{e(cap)}</figcaption></figure>'
            )
        cards_html = [
            f'<figure class="mini-card" onclick="openLightbox(\'assets/cards/{e(fn)}\', \'{e(fn)}\')">'
            f'<img src="assets/cards/{e(fn)}" alt="{e(fn)}" loading="lazy"/>'
            f'<figcaption>{e(fn.replace(".png",""))}</figcaption></figure>'
            for fn in data["card_arts"]
        ]
        maps_html = [
            f'<figure class="mini-card" onclick="openLightbox(\'assets/key_art/{e(fn)}\', \'{e(fn)}\')">'
            f'<img src="assets/key_art/{e(fn)}" alt="{e(fn)}" loading="lazy"/>'
            f'<figcaption>{e(fn.replace(".png",""))}</figcaption></figure>'
            for fn in data["maps"]
        ]
        audio_html = [
            f'<div class="audio-box"><strong>{e(audio_labels.get(fn, fn))}</strong><br/>'
            f'<audio controls preload="none" src="assets/audio_samples/{e(fn)}"></audio></div>'
            for fn in data["audio_samples"]
        ]
        keyart_block = f'<div class="cards-grid">{"".join(maps_html + cards_html)}</div>'
        audio_block = f'<div class="audio-row">{"".join(audio_html)}</div>'
        logo_src = "assets/key_art/title_lialo.png"

    comic_html_items = []
    for sc in story_samples["scenes"]:  # type: ignore[index]
        lis = []
        for idx_p, pf in enumerate(sc["panels"], start=1):  # type: ignore[arg-type]
            spk = f"[{pf['speaker']}] " if pf.get("speaker") else ""
            txt_en = pf.get("caption_en") or pf.get("bubble_en", "")
            txt_cs = pf.get("caption_cs") or pf.get("bubble_cs", "")
            lis.append(f"<li><strong>Panel {idx_p}:</strong> {e(spk)}EN: &ldquo;{e(txt_en)}&rdquo; &bull; CS: &ldquo;{e(txt_cs)}&rdquo;</li>")
        comic_html_items.append(f"<h4>{e(str(sc['id']))} &mdash; {e(str(sc['title_en']))}</h4><ul>{''.join(lis)}</ul>")

    return f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8"/>
<meta name="viewport" content="width=device-width, initial-scale=1"/>
<title>LIALO ({e(data['alpha_version'])}) — Critics &amp; Press Review Kit v2 • Fujira Studios</title>
<style>
  :root {{
    --bg: #0f0b08; --panel: #1b140f; --panel2: #241b13;
    --gold: #dfb358; --gold2: #f4d68c; --ink: #ede3cf; --muted: #b7a78e; --border: #5a4224;
  }}
  * {{ box-sizing: border-box; }}
  body {{ margin: 0; font-family: Georgia, "Times New Roman", serif; background: var(--bg); color: var(--ink); line-height: 1.55; }}
  .layout {{ display: grid; grid-template-columns: 268px 1fr; min-height: 100vh; }}
  aside {{ position: sticky; top: 0; height: 100vh; overflow-y: auto; background: #140f0b; border-right: 1px solid var(--border); padding: 24px 18px; }}
  aside img.logo {{ width: 100%; max-width: 210px; display: block; margin: 0 auto 14px; }}
  aside h2 {{ color: var(--gold); font-size: 13px; letter-spacing: 1.4px; text-transform: uppercase; margin: 18px 0 8px; }}
  aside a {{ display: block; color: var(--muted); text-decoration: none; padding: 5px 8px; border-radius: 5px; font-size: 13.5px; }}
  aside a:hover {{ background: var(--panel2); color: var(--gold2); }}
  main {{ padding: 34px 44px 72px; max-width: 1240px; }}
  .hero {{ background: linear-gradient(135deg, #21170f, #130e0a); border: 1px solid var(--gold); border-radius: 10px; padding: 28px 32px; margin-bottom: 30px; }}
  .hero h1 {{ margin: 0 0 8px; color: var(--gold2); font-size: 32px; letter-spacing: 0.5px; }}
  .badges {{ display: flex; flex-wrap: wrap; gap: 8px; margin-top: 14px; }}
  .badge {{ background: #2c2016; border: 1px solid var(--border); color: var(--gold); padding: 4px 10px; border-radius: 999px; font-size: 12px; font-family: system-ui, sans-serif; }}
  section {{ margin-top: 38px; padding-top: 14px; border-top: 1px solid #2b2016; }}
  h2.sec {{ color: var(--gold); font-size: 23px; margin: 0 0 14px; }}
  h3.sub {{ color: var(--gold2); font-size: 17px; margin: 22px 0 8px; }}
  .grid-2 {{ display: grid; grid-template-columns: repeat(auto-fit, minmax(290px, 1fr)); gap: 16px; }}
  .box {{ background: var(--panel); border: 1px solid var(--border); border-radius: 8px; padding: 16px 18px; }}
  pre {{ background: #110c09; border: 1px solid var(--border); border-radius: 8px; padding: 14px; overflow-x: auto; font-size: 12.5px; line-height: 1.45; color: #eadcc4; }}
  .gallery {{ display: grid; grid-template-columns: repeat(auto-fill, minmax(280px, 1fr)); gap: 14px; }}
  .cards-grid {{ display: grid; grid-template-columns: repeat(auto-fill, minmax(175px, 1fr)); gap: 12px; }}
  figure {{ margin: 0; background: var(--panel); border: 1px solid var(--border); border-radius: 8px; overflow: hidden; cursor: pointer; transition: transform .15s, border-color .15s; }}
  figure:hover {{ transform: translateY(-2px); border-color: var(--gold); }}
  figure img {{ width: 100%; display: block; object-fit: cover; }}
  .shot-card img {{ aspect-ratio: 16/9; }}
  .mini-card img {{ aspect-ratio: 3/4; object-fit: contain; background: #120d0a; padding: 6px; }}
  figcaption {{ padding: 8px 10px; font-size: 12.5px; color: var(--muted); font-family: system-ui, sans-serif; }}
  table {{ width: 100%; border-collapse: collapse; margin-top: 10px; font-size: 13.5px; font-family: system-ui, sans-serif; }}
  th, td {{ border: 1px solid #352719; padding: 8px 10px; text-align: left; vertical-align: top; }}
  th {{ background: #261b12; color: var(--gold2); position: sticky; top: 0; }}
  tr:nth-child(even) td {{ background: #16110d; }}
  .audio-row {{ display: grid; grid-template-columns: repeat(auto-fit, minmax(250px, 1fr)); gap: 14px; }}
  .audio-box {{ background: var(--panel); border: 1px solid var(--border); padding: 14px; border-radius: 8px; }}
  .audio-box audio {{ width: 100%; margin-top: 8px; }}
  #lightbox {{ display: none; position: fixed; inset: 0; background: rgba(6,4,3,0.92); z-index: 999; align-items: center; justify-content: center; flex-direction: column; padding: 24px; }}
  #lightbox.open {{ display: flex; }}
  #lightbox img {{ max-width: 94vw; max-height: 84vh; border: 2px solid var(--gold); border-radius: 6px; }}
  #lightbox p {{ color: var(--gold2); margin-top: 12px; font-family: system-ui, sans-serif; }}
  @media (max-width: 860px) {{ .layout {{ grid-template-columns: 1fr; }} aside {{ position: static; height: auto; }} main {{ padding: 20px; }} }}
</style>
</head>
<body>
<div class="layout">
  <aside>
    <img class="logo" src="{logo_src}" alt="LIALO Logo"/>
    <h2>Press Kit v2 ({e(data['alpha_version'])})</h2>
    <a href="#facts">1. Fact Sheet &amp; Pitch</a>
    <a href="#story">2. Seals, Story &amp; Classes</a>
    <a href="#benchmarks">3. GPU FPS &amp; Balance Data</a>
    <a href="#code">4. Source Code &amp; Scripts</a>
    <a href="#screenshots">5. Screenshots ({len(data['screenshots'])})</a>
    <a href="#keyart">6. Maps &amp; Card Art</a>
    <a href="#audio">7. Audio Samples (4 MP3s)</a>
    <a href="#opponents">8. 20 Unique Opponents</a>
    <a href="#cards">9. 20 Power Cards</a>
    <a href="#relics">10. Relics, Swords &amp; Elixirs</a>
    <a href="#tech">11. Release Notes &amp; Rights</a>
  </aside>
  <main>
    <div class="hero">
      <h1>LIALO — Critics &amp; Press Review Kit v2</h1>
      <p><strong>Fujira Studios</strong> • Historical <em>Prší</em> Roguelike Deckbuilder, 3D Tavern Duels, 10 World Languages, 27 Motion-Comics &amp; LAN/VPN + Bot Multiplayer.</p>
      <div class="badges">
        <span class="badge">Build: {e(data['alpha_version'])} ({e(data['alpha_date'])})</span>
        <span class="badge">Godot 4.7.2 • OpenGL 3.3</span>
        <span class="badge">10 Languages • {metrics['i18n_keys']:,} Keys</span>
        <span class="badge">20 Unique Opponents &amp; Modifiers</span>
        <span class="badge">Zero "n/a" Telemetry Gaps</span>
      </div>
    </div>

    <section id="facts">
      <h2 class="sec">1. Fact Sheet &amp; Closed Beta Scope</h2>
      <div class="grid-2">
        <div class="box">
          <strong>Release &amp; Build Info</strong>
          <ul>
            <li><strong>Studio:</strong> Fujira Studios (auto-migrates legacy saves)</li>
            <li><strong>Binary:</strong> Windows 64-bit • <code>LIALO.exe</code> ({e(str(metrics['exe_mb']))}) / ZIP ({e(str(metrics['zip_mb']))})</li>
            <li><strong>Modes:</strong> 1P Campaign (20 Duels + Ascension 1–10 + Endless) &amp; Honest 2–4P LAN/ZeroTier/Radmin Table + Practice vs. 3 AI Bots</li>
            <li><strong>Scope:</strong> {metrics['gd_files']} scripts ({metrics['gd_lines']:,} lines), {metrics['shader_count']} shaders, 27 comics (80 panels), {metrics['glb_count']} GLB 3D models, {metrics['i18n_keys']:,} keys × 10 locales</li>
          </ul>
        </div>
        <div class="box">
          <strong>Key Closed Beta v0.3.0 Upgrades</strong>
          <ul>
            <li><strong>2-Layer HUD + Mutex:</strong> Clean battle HUD with exclusive Log <code>[L]</code>, Piles <code>[I]</code>, Guide <code>[F1]</code> &amp; 1-click remapping.</li>
            <li><strong>Turn Timer Freedom:</strong> Configurable timer incl. <code>0 s (No Limit)</code> &amp; first-launch quick setup.</li>
            <li><strong>10 World Languages:</strong> <code>cs, en, zh_CN, es, de, fr, pt_BR, ru, ja, ko</code> + SIL OFL fallbacks.</li>
            <li><strong>Balanced Economy:</strong> Single Source of Truth scaling + 20 unique stage modifiers verified across 250 AI runs.</li>
          </ul>
        </div>
      </div>
    </section>

    <section id="story">
      <h2 class="sec">2. The Five Seals Codex, Story &amp; Card Classes</h2>
      <div class="box">
        <p><strong>Chronicle of the Ouroboros Tavern:</strong> Guided by cursed scribe <strong>Magister Theodoric</strong>, duel across Ancient Egypt, Imperial Rome, Medieval Bohemia, the Caribbean Golden Age of Piracy, and 1920s Prohibition America to reclaim the <strong>Five Seals</strong> across 27 woodcut motion-comics and 3 Chronicle Endings.</p>
      </div>
      <table>
        <thead><tr><th>#</th><th>Seal (EN / CZ)</th><th>Era</th><th>Seal Keeper</th></tr></thead>
        <tbody>{render_rows(seals_rows)}</tbody>
      </table>
      <br/>
      <table>
        <thead><tr><th>Class</th><th>Name (EN / CZ)</th><th>Shop Cost</th><th>Florins / Play</th><th>Combat Effect</th></tr></thead>
        <tbody>{render_rows(cl_rows)}</tbody>
      </table>
    </section>

    <section id="benchmarks">
      <h2 class="sec">3. Real OpenGL 3.3 GPU FPS Benchmark &amp; 250-Run Balance Telemetry</h2>
      <div class="grid-2">
        <div class="box">
          <strong>Real GPU Benchmark Report (<code>BENCHMARK_GPU_REPORT.md</code>)</strong>
          <pre>{e(data['bench_gpu_md'].strip())}</pre>
        </div>
        <div class="box">
          <strong>250-Run Monte Carlo Balance Report (<code>BALANCE_SIM_REPORT.md</code>)</strong>
          <pre>{e(data['balance_sim_md'].strip())}</pre>
        </div>
      </div>
    </section>

    <section id="code">
      <h2 class="sec">4. Auditable Source Code Excerpts &amp; Multilingual Narrative Samples</h2>
      <div class="grid-2">
        <div class="box">
          <h3 class="sub"><code>lialo_catalog.gd</code> — CARD_CLASSES</h3>
          <pre>{e(str(excerpts['card_classes_src']))}</pre>
        </div>
        <div class="box">
          <h3 class="sub"><code>scoring_engine.gd</code> — calculate_hand_score()</h3>
          <pre>{e(str(excerpts['scoring_src']))}</pre>
        </div>
      </div>
      <h3 class="sub">Comic Script &amp; Cross-Script Localization Excerpts</h3>
      <div class="box">{''.join(comic_html_items)}</div>
      <table>
        <thead><tr><th>Locale</th><th>Theodoric Opening Line (<code>story.battle_table_3d.752f513a</code>)</th></tr></thead>
        <tbody>{render_rows(ml_rows)}</tbody>
      </table>
    </section>

    <section id="screenshots">
      <h2 class="sec">5. High-Resolution Screenshots (Click any image to zoom)</h2>
      <div class="gallery">{"".join(shots_html)}</div>
    </section>

    <section id="keyart">
      <h2 class="sec">6. Key Art, Regional Cartography &amp; Signature Power Cards</h2>
      {keyart_block}
    </section>

    <section id="audio">
      <h2 class="sec">7. Soundtrack &amp; SFX Review Samples (4 MP3s)</h2>
      {audio_block}
    </section>

    <section id="opponents">
      <h2 class="sec">8. Campaign Eras &amp; 20 Named Opponents</h2>
      <table>
        <thead><tr><th>Era</th><th>Stage</th><th>Location</th><th>Opponent</th><th>Mult</th><th>Reward</th><th>Modifier</th></tr></thead>
        <tbody>{render_rows(opp_rows)}</tbody>
      </table>
    </section>

    <section id="cards">
      <h2 class="sec">9. All 20 Active Power Cards</h2>
      <table>
        <thead><tr><th>ID</th><th>Name (EN / CZ)</th><th>Class</th><th>Effect</th></tr></thead>
        <tbody>{render_rows(spec_rows)}</tbody>
      </table>
    </section>

    <section id="relics">
      <h2 class="sec">10. Relics (13 Passive + 10 3D Table), 5 Wager Swords &amp; 7 Alchemy Elixirs</h2>
      <table>
        <thead><tr><th>ID</th><th>Passive Relic (EN / CZ)</th><th>Cost</th><th>Effect</th></tr></thead>
        <tbody>{render_rows(rel_rows)}</tbody>
      </table>
      <br/>
      <table>
        <thead><tr><th>ID</th><th>3D Tabletop Relic (EN / CZ)</th><th>Charges</th><th>Cost</th><th>Table Action</th></tr></thead>
        <tbody>{render_rows(tr_rows)}</tbody>
      </table>
      <br/>
      <table>
        <thead><tr><th>ID</th><th>Wager Sword (EN / CZ)</th><th>Cost</th><th>Description</th></tr></thead>
        <tbody>{render_rows(sw_rows)}</tbody>
      </table>
      <br/>
      <table>
        <thead><tr><th>ID</th><th>Alchemy Elixir (EN / CZ)</th><th>Cost</th><th>Effect</th></tr></thead>
        <tbody>{render_rows(al_rows)}</tbody>
      </table>
    </section>

    <section id="tech">
      <h2 class="sec">11. Release Notes, SmartScreen Info &amp; Editorial Usage Rights</h2>
      <div class="box">
        <ul>
          <li><strong>Windows SmartScreen Note:</strong> <code>LIALO.exe</code> is an unsigned Closed Beta binary — click <em>More info → Run anyway</em> if SmartScreen prompts. Code-signing is planned prior to the public Steam Next Fest demo.</li>
          <li><strong>Audio &amp; Save Integrity:</strong> 5 <code>AudioServer</code> buses + Master Limiter (-0.5 dB), smooth BGM ducking, atomic <code>SaveStore</code> with <code>.bak</code> recovery, and zero orphan node leaks.</li>
          <li><strong>Usage Rights:</strong> Press, critics, and video creators are granted full editorial permission to publish all bundled artwork, screenshots, telemetry data, and audio samples with attribution to <strong>Fujira Studios</strong>.</li>
        </ul>
      </div>
    </section>
  </main>
</div>
<div id="lightbox" onclick="this.classList.remove('open')">
  <img id="lb-img" src="" alt=""/>
  <p id="lb-cap"></p>
</div>
<script>
function openLightbox(src, cap) {{
  document.getElementById('lb-img').src = src;
  document.getElementById('lb-cap').textContent = cap;
  document.getElementById('lightbox').classList.add('open');
}}
</script>
</body>
</html>"""


def to_data_uri(img_path: Path, max_w: int = 1120, quality: int = 72, keep_png: bool = False) -> str:
    with Image.open(img_path) as im:
        if im.width > max_w:
            nh = max(1, int(round(im.height * (max_w / float(im.width)))))
            im = im.resize((max_w, nh), Image.Resampling.LANCZOS)
        buf = io.BytesIO()
        if keep_png:
            im.save(buf, format="PNG", optimize=True)
            mime = "image/png"
        else:
            if im.mode in ("RGBA", "LA", "P"):
                bg = Image.new("RGB", im.size, (18, 13, 10))
                rgba = im.convert("RGBA")
                bg.paste(rgba, mask=rgba.split()[3])
                im = bg
            else:
                im = im.convert("RGB")
            im.save(buf, format="JPEG", quality=quality, optimize=True)
            mime = "image/jpeg"
        b64 = base64.b64encode(buf.getvalue()).decode("ascii")
        return f"data:{mime};base64,{b64}"


def save_resized_jpg(src: Path, dst: Path, max_w: int = 1280, quality: int = 82) -> None:
    dst.parent.mkdir(parents=True, exist_ok=True)
    with Image.open(src) as im:
        if im.width > max_w:
            nh = max(1, int(round(im.height * (max_w / float(im.width)))))
            im = im.resize((max_w, nh), Image.Resampling.LANCZOS)
        im.convert("RGB").save(dst, format="JPEG", quality=quality, optimize=True)


def build_deck_forge_composite(img_a: Path, img_b: Path, dst: Path) -> None:
    with Image.open(img_a) as a, Image.open(img_b) as b:
        w_cell = 900
        ha = int(round(a.height * (w_cell / float(a.width))))
        hb = int(round(b.height * (w_cell / float(b.width))))
        ra = a.convert("RGB").resize((w_cell, ha), Image.Resampling.LANCZOS)
        rb = b.convert("RGB").resize((w_cell, hb), Image.Resampling.LANCZOS)
        canvas = Image.new("RGB", (w_cell * 2 + 24, max(ha, hb) + 24), (16, 12, 9))
        canvas.paste(ra, (8, 12))
        canvas.paste(rb, (w_cell + 16, 12))
        canvas.save(dst, format="JPEG", quality=82, optimize=True)


def build_maps_and_cards_sheet(kit_dir: Path, maps: list[str], card_arts: list[str], dst: Path, ver_label: str) -> None:
    W = 1600
    canvas = Image.new("RGB", (W, 1320), (16, 12, 9))
    draw = ImageDraw.Draw(canvas)
    try:
        font_hdr = ImageFont.truetype("C:/Windows/Fonts/georgiab.ttf", 26)
        font_lbl = ImageFont.truetype("C:/Windows/Fonts/georgia.ttf", 17)
    except Exception:
        font_hdr = ImageFont.load_default()
        font_lbl = ImageFont.load_default()

    x_text = 32
    logo_p = kit_dir / "assets" / "key_art" / "title_lialo.png"
    if logo_p.exists():
        with Image.open(logo_p) as lg:
            lw = 260
            lh = int(round(lg.height * (lw / float(lg.width))))
            l_res = lg.convert("RGBA").resize((lw, lh), Image.Resampling.LANCZOS)
            canvas.paste(l_res, (28, 18), mask=l_res.split()[3])
            x_text = 310
    draw.text((x_text, 44), f"LIALO ({ver_label}) — 5 Regional Cartography Maps & 8 Signature Power Cards", fill=(240, 206, 126), font=font_hdr)

    y_maps = 148
    map_w = 294
    map_h = 200
    for idx, fn in enumerate(maps[:5]):
        mx = 28 + idx * (map_w + 18)
        with Image.open(kit_dir / "assets" / "key_art" / fn) as mp:
            rm = mp.convert("RGB").resize((map_w, map_h), Image.Resampling.LANCZOS)
            canvas.paste(rm, (mx, y_maps))
        draw.rectangle([mx, y_maps, mx + map_w, y_maps + map_h], outline=(168, 128, 64), width=2)
        draw.text((mx + 6, y_maps + map_h + 6), fn.replace(".png", "").upper(), fill=(224, 198, 150), font=font_lbl)

    draw.text((28, 396), "Signature & Mythic Era Power Card Illustrations", fill=(223, 179, 88), font=font_hdr)
    cw, ch = 260, 380
    gap_x = (W - 56 - 4 * cw) // 3
    for i, fn in enumerate(card_arts[:8]):
        col = i % 4
        row = i // 4
        cx = 28 + col * (cw + gap_x)
        cy = 442 + row * (ch + 44)
        with Image.open(kit_dir / "assets" / "cards" / fn) as cp:
            rgba = cp.convert("RGBA")
            bg = Image.new("RGB", (cw, ch), (22, 16, 12))
            rgba.thumbnail((cw - 8, ch - 8), Image.Resampling.LANCZOS)
            bg.paste(rgba, ((cw - rgba.width) // 2, (ch - rgba.height) // 2), mask=rgba.split()[3])
            canvas.paste(bg, (cx, cy))
        draw.rectangle([cx, cy, cx + cw, cy + ch], outline=(188, 144, 72), width=2)
        draw.text((cx + 6, cy + ch + 6), fn.replace(".png", ""), fill=(235, 218, 184), font=font_lbl)

    canvas.save(dst, format="JPEG", quality=82, optimize=True)


def main() -> None:
    assert BENCH_GPU_PATH.exists(), f"Missing GPU benchmark report: {BENCH_GPU_PATH}"
    assert BALANCE_SIM_PATH.exists(), f"Missing balance sim report: {BALANCE_SIM_PATH}"

    cat = (ROOT / "scripts" / "lialo_catalog.gd").read_text(encoding="utf-8")
    story_txt = (ROOT / "scripts" / "campaign" / "campaign_story_data.gd").read_text(encoding="utf-8")

    arch_cards = set(re.findall(r'"(SPEC_[^"]+)"', cat[cat.find("ARCHIVED_CARD_IDS"):cat.find("ARCHIVED_RELIC_IDS")]))
    arch_rels = set(re.findall(r'"(REL_[^"]+)"', cat[cat.find("ARCHIVED_RELIC_IDS"):cat.find("TEMPORARILY_HIDDEN_RELICS")]))

    specs = [x for x in parse_dict_list(cat, "const POWER_CARDS", "const RELICS", "SPEC_") if x["id"] not in arch_cards]
    rels = [x for x in parse_dict_list(cat, "const RELICS", "const ALCHEMY_ITEMS", "REL_") if x["id"] not in arch_rels]
    alcs = parse_dict_list(cat, "const ALCHEMY_ITEMS", "const ERA_STAGES", "ALC_")
    swords = parse_dict_list(cat, "const SWORD_SKINS", "const TABLE_RELICS", "SWORD_")
    trelics = parse_dict_list(cat, "const TABLE_RELICS", None, "TRELIC_")
    classes = parse_card_classes(cat)
    era_stages = parse_era_stages(cat)
    seals = parse_seals(story_txt)

    m_ver = re.search(r'const ALPHA_VERSION\s*:?=\s*"([^"]+)"', cat)
    m_dt = re.search(r'const ALPHA_BUILD_DATE\s*:?=\s*"([^"]+)"', cat)
    m_sch = re.search(r'const SAVE_SCHEMA_VERSION\s*:?=\s*(\d+)', cat)
    ver_label = m_ver.group(1) if m_ver else "Closed Beta v0.3.0"

    assert len(specs) == 20, f"Expected 20 active specs, got {len(specs)}"
    assert len(rels) == 13, f"Expected 13 active rels, got {len(rels)}"
    assert len(trelics) == 10, f"Expected 10 table relics, got {len(trelics)}"
    assert len(swords) == 5, f"Expected 5 swords, got {len(swords)}"
    assert len(alcs) == 7, f"Expected 7 alchemy elixirs, got {len(alcs)}"
    assert sum(len(v) for v in era_stages.values()) == 20, "Expected 20 era stages"

    # Prepare clean kit directory
    if KIT_DIR.exists():
        shutil.rmtree(KIT_DIR)
    for sub in ["assets/screenshots", "assets/key_art", "assets/cards", "assets/audio_samples", "docs"]:
        (KIT_DIR / sub).mkdir(parents=True, exist_ok=True)

    # Copy all 16 screenshots
    qa_dir = ROOT / "screenshots" / "overhaul_qa"
    screenshots = sorted([f for f in os.listdir(qa_dir) if f.lower().endswith(".png")])
    for fn in screenshots:
        shutil.copy2(qa_dir / fn, KIT_DIR / "assets" / "screenshots" / fn)

    # Refresh docs/media/ with 8 crisp JPGs for GitHub README.md
    DOCS_MEDIA_DIR.mkdir(parents=True, exist_ok=True)
    (DOCS_MEDIA_DIR / ".gdignore").write_text("", encoding="utf-8")
    docs_media_map = [
        ("01_fujira_intro.png", "01_fujira_intro.jpg"),
        ("02_lobby.png", "02_lobby.jpg"),
        ("03_world_map_3d.png", "03_world_map_3d.jpg"),
        ("04_region_antika.png", "04_region_antika.jpg"),
        ("07_battle_egypt_hud_props.png", "05_battle_table.jpg"),
        ("08_power_and_mythic_era_cards.png", "06_cards_showcase.jpg"),
        ("13b_mp_arena.png", "07_mp_arena_4p.jpg"),
        ("14_i18n_10_languages.png", "08_i18n_10_languages.jpg"),
    ]
    for src_png, dst_jpg in docs_media_map:
        save_resized_jpg(qa_dir / src_png, DOCS_MEDIA_DIR / dst_jpg, max_w=1280, quality=82)

    # Copy key art & regional maps
    key_art_sources = [
        (ROOT / "icon.png", "icon.png"),
        (ROOT / "assets" / "lobby" / "title_lialo.png", "title_lialo.png"),
        (ROOT / "assets" / "ui" / "lobby_tavern_handdrawn.png", "lobby_tavern_handdrawn.png"),
        (ROOT / "assets" / "lobby" / "sign_wood.png", "sign_wood.png"),
    ]
    for src, dst_name in key_art_sources:
        if src.exists():
            shutil.copy2(src, KIT_DIR / "assets" / "key_art" / dst_name)

    maps: list[str] = []
    for f in sorted(os.listdir(ROOT / "assets" / "maps")):
        if f.lower().endswith(".png"):
            shutil.copy2(ROOT / "assets" / "maps" / f, KIT_DIR / "assets" / "key_art" / f)
            maps.append(f)

    # Copy signature card art
    card_art_candidates = [
        "SPEC_VAMPIRE.png", "SPEC_STORM.png", "SPEC_PHOENIX.png",
        "SPEC_ERA_RA.png", "SPEC_ERA_AQUILA.png", "SPEC_ERA_GOLEM.png",
        "SPEC_ERA_KRAKEN.png", "SPEC_ERA_TOMMY.png",
    ]
    card_arts: list[str] = []
    for fn in card_art_candidates:
        src = ROOT / "assets" / "cards" / fn
        if src.exists():
            shutil.copy2(src, KIT_DIR / "assets" / "cards" / fn)
            card_arts.append(fn)

    # Copy all 4 curated Press Kit MP3 samples from docs/press_kit/audio/
    audio_candidates = [
        "01_bgm_lobby_znelka.mp3",
        "02_bgm_era1_egypt.mp3",
        "03_bgm_battle_epic.mp3",
        "04_sfx_combat_showcase.mp3",
    ]
    audio_samples: list[str] = []
    for fn in audio_candidates:
        src = AUDIO_SRC_DIR / fn
        assert src.exists(), f"Missing curated Press Kit MP3 sample: {src}"
        shutil.copy2(src, KIT_DIR / "assets" / "audio_samples" / fn)
        audio_samples.append(fn)

    # Copy tester & benchmark docs into kit/docs/
    for src_p in [
        ROOT / "docs" / "alpha" / "README_TESTERS_CZ_EN.txt",
        ROOT / "docs" / "alpha" / "ALPHA_TESTER_CHECKLIST.md",
        BENCH_GPU_PATH,
        BALANCE_SIM_PATH,
    ]:
        shutil.copy2(src_p, KIT_DIR / "docs" / src_p.name)

    metrics = collect_repo_metrics()
    excerpts = extract_code_excerpts(cat)
    story_samples = extract_story_samples(story_txt)

    data = {
        "alpha_version": ver_label,
        "alpha_date": m_dt.group(1) if m_dt else "2026-12-06",
        "save_schema": m_sch.group(1) if m_sch else "2",
        "specs": specs,
        "rels": rels,
        "trelics": trelics,
        "swords": swords,
        "alcs": alcs,
        "classes": classes,
        "era_stages": era_stages,
        "seals": seals,
        "screenshots": screenshots,
        "maps": maps,
        "card_arts": card_arts,
        "audio_samples": audio_samples,
        "metrics": metrics,
        "excerpts": excerpts,
        "story_samples": story_samples,
        "bench_gpu_md": BENCH_GPU_PATH.read_text(encoding="utf-8"),
        "balance_sim_md": BALANCE_SIM_PATH.read_text(encoding="utf-8"),
    }

    # Write tracked Markdown dossier + copy to kit root
    DOCS_OUT.parent.mkdir(parents=True, exist_ok=True)
    md_text = build_markdown_dossier(data)
    assert "n/a" not in md_text.lower(), "Unexpected 'n/a' placeholder in Dossier!"
    DOCS_OUT.write_text(md_text, encoding="utf-8", newline="\n")
    (KIT_DIR / "LIALO_CRITICS_REVIEW_DOSSIER.md").write_text(md_text, encoding="utf-8", newline="\n")

    # Write interactive HTML press hub
    html_text = build_html_hub(data)
    html_path = KIT_DIR / "LIALO_Critics_Review_Kit.html"
    html_path.write_text(html_text, encoding="utf-8", newline="\n")

    # Verify all relative assets referenced in HTML exist inside KIT_DIR
    missing_refs = []
    for ref in re.findall(r'(?:src|href)="(assets/[^"]+|docs/[^"]+|LIALO_CRITICS_REVIEW_DOSSIER\.md)"', html_text):
        if not (KIT_DIR / ref).exists():
            missing_refs.append(ref)
    assert not missing_refs, f"Broken HTML asset references: {missing_refs}"

    # Package full Press Kit ZIP
    if ZIP_OUT.exists():
        ZIP_OUT.unlink()
    file_count = 0
    with zipfile.ZipFile(ZIP_OUT, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as zf:
        for p in sorted(KIT_DIR.rglob("*")):
            if p.is_file():
                zf.write(p, arcname=f"LIALO_Critics_Review_Kit_v0.3/{p.relative_to(KIT_DIR).as_posix()}")
                file_count += 1

    with zipfile.ZipFile(ZIP_OUT, "r") as zf:
        bad = zf.testzip()
        assert bad is None, f"ZIP integrity failed at {bad}"

    # Build AI-Friendly 16-File Upload Pack (<= 20 files max for ChatGPT/Claude/Gemini)
    if AI_PACK_DIR.exists():
        shutil.rmtree(AI_PACK_DIR)
    AI_PACK_DIR.mkdir(parents=True, exist_ok=True)

    ai_banner = (
        "<!-- AI CRITIC REVIEW INSTRUCTIONS -->\n"
        f"> **For AI Critics / Reviewers:** This dossier + the 15 attached JPGs form the complete review pack for **LIALO ({ver_label})**. "
        "All OpenGL 3.3 GPU benchmarks, 250-run balance telemetry, Five Seals, source code excerpts, multilingual samples, and audio metadata are included directly below.\n\n"
    )
    (AI_PACK_DIR / "00_LIALO_COMPLETE_REVIEW_DOSSIER.md").write_text(ai_banner + md_text, encoding="utf-8", newline="\n")

    single_shot_map = [
        ("01_fujira_intro.png", "01_fujira_intro.jpg"),
        ("02_lobby.png", "02_lobby.jpg"),
        ("03_world_map_3d.png", "03_world_map_3d.jpg"),
        ("04_region_antika.png", "04_region_antika.jpg"),
        ("06_pirate_ocean_3d.png", "05_pirate_ocean_3d.jpg"),
        ("07_battle_egypt_hud_props.png", "06_battle_egypt_hud_props.jpg"),
        ("08_power_and_mythic_era_cards.png", "07_power_and_mythic_cards.jpg"),
        ("10_peddler_shop_icons.png", "09_peddler_shop_3d.jpg"),
        ("11_options_3d.png", "10_options_3d.jpg"),
        ("12_comic_cutscene.png", "11_comic_cutscene.jpg"),
        ("13a_mp_lobby.png", "12_mp_lobby.jpg"),
        ("13b_mp_arena.png", "13_mp_arena.jpg"),
        ("14_i18n_10_languages.png", "15_i18n_10_languages.jpg"),
    ]
    for src_png, dst_jpg in single_shot_map:
        save_resized_jpg(qa_dir / src_png, AI_PACK_DIR / dst_jpg, max_w=1280, quality=80)

    build_deck_forge_composite(
        qa_dir / "09a_deck_builder_step2_power.png",
        qa_dir / "09b_deck_builder_step4_relics.png",
        AI_PACK_DIR / "08_deck_forge_sheet.jpg",
    )
    maps_cards_sheet_tmp = KIT_DIR / "assets" / "key_art" / "maps_and_cards_sheet.jpg"
    build_maps_and_cards_sheet(KIT_DIR, maps, card_arts, maps_cards_sheet_tmp, ver_label)
    shutil.copy2(maps_cards_sheet_tmp, AI_PACK_DIR / "14_maps_and_power_cards_sheet.jpg")

    ai_files = sorted([p for p in AI_PACK_DIR.iterdir() if p.is_file()])
    assert len(ai_files) == 16, f"Expected 16 AI pack files, got {len(ai_files)}"

    if AI_PACK_ZIP_OUT.exists():
        AI_PACK_ZIP_OUT.unlink()
    with zipfile.ZipFile(AI_PACK_ZIP_OUT, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6) as azf:
        for p in ai_files:
            azf.write(p, arcname=f"LIALO_AI_Critic_Upload_Pack/{p.name}")
    with zipfile.ZipFile(AI_PACK_ZIP_OUT, "r") as azf:
        assert azf.testzip() is None

    # Build Single Self-Contained HTML
    inline_map: dict[str, str] = {}
    inline_map["assets/key_art/title_lialo.png"] = to_data_uri(KIT_DIR / "assets" / "key_art" / "title_lialo.png", max_w=460, keep_png=True)
    for fn in screenshots:
        inline_map[f"assets/screenshots/{fn}"] = to_data_uri(qa_dir / fn, max_w=1120, quality=72, keep_png=False)
    inline_map["assets/key_art/maps_and_cards_sheet.jpg"] = to_data_uri(maps_cards_sheet_tmp, max_w=1380, quality=78, keep_png=False)

    data["_inline_images"] = inline_map
    single_html = build_html_hub(data)
    assert 'src="assets/' not in single_html, "SingleFile HTML still has external assets/ reference!"
    SINGLE_HTML_OUT.write_text(single_html, encoding="utf-8", newline="\n")
    maps_cards_sheet_tmp.unlink(missing_ok=True)

    ai_pack_mb = sum(p.stat().st_size for p in ai_files) / (1024 * 1024)
    print(f"PRESS_KIT_OK: docs={DOCS_OUT} (seals={len(seals)}, audio={len(audio_samples)}, shots={len(screenshots)})")
    print(f"PRESS_KIT_DIR: {KIT_DIR} ({file_count} files)")
    print(f"PRESS_KIT_ZIP: {ZIP_OUT} ({ZIP_OUT.stat().st_size / (1024*1024):.2f} MB)")
    print(f"SINGLE_HTML_OK: {SINGLE_HTML_OUT} ({SINGLE_HTML_OUT.stat().st_size / (1024*1024):.2f} MB)")
    print(f"AI_UPLOAD_PACK_OK: {AI_PACK_DIR} ({len(ai_files)} files, {ai_pack_mb:.2f} MB)")
    print(f"AI_UPLOAD_ZIP_OK: {AI_PACK_ZIP_OUT} ({AI_PACK_ZIP_OUT.stat().st_size / (1024*1024):.2f} MB)")


if __name__ == "__main__":
    main()
