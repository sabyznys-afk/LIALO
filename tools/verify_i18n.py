#!/usr/bin/env python3
"""
Static & asset validator for LIALO v0.3.0 localization.

Checks:
  1. Required locales present ('en', 'cs'), 'uk' absent.
  2. Valid UTF-8 JSON across all {ui,catalog,story}.json packs, >= 1,580 EN keys,
     non-empty strings, and 100% key parity with 'en'.
  3. Placeholder parity with 'en':
     - Named {key} placeholders: set equality
     - Ordered printf (%d, %s, %+d, %.1f, etc.) placeholders: ordered list equality
  4. Guard against hardcoded English UI strings in peddler_stall_3d.gd & mp_battle_table_3d.gd.
  5. Guard against binary Czech branches (== "cs", != "cs", if cs else, _is_cs() call)
     outside LialoI18n / LialoTheme / legacy compat helpers.
  6. FontTools glyph coverage check across the 8-font stack (zero missing non-space glyphs).
"""

from __future__ import annotations

import json
import pathlib
import re
import sys
from typing import Dict, List, Set

from fontTools.ttLib import TTFont

REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
I18N_DIR = REPO_ROOT / "assets" / "i18n"
SCRIPTS_DIR = REPO_ROOT / "scripts"
DOMAINS = ("ui", "catalog", "story")
MIN_EN_KEYS = 1580

FONT_STACK = [
    REPO_ROOT / "assets/fonts/LialoDisplay.ttf",
    REPO_ROOT / "assets/fonts/LialoBody.ttf",
    REPO_ROOT / "assets/fonts/fallbacks/NotoSerif-Regular.ttf",
    REPO_ROOT / "assets/fonts/fallbacks/NotoSerifSC-Regular.otf",
    REPO_ROOT / "assets/fonts/fallbacks/NotoSerifJP-Regular.otf",
    REPO_ROOT / "assets/fonts/fallbacks/NotoSerifKR-Regular.otf",
    REPO_ROOT / "assets/fonts/fallbacks/NotoSansSymbols2-Regular.ttf",
    REPO_ROOT / "assets/fonts/fallbacks/NotoSansSymbols-Regular.ttf",
]

NAMED_PH_RE = re.compile(r"\{([a-zA-Z0-9_]+)\}")
PRINTF_PH_RE = re.compile(r"%(?:\+|-)?(?:\d+)?(?:\.\d+)?[sdfxX]")


def load_locale_pack(lang_dir: pathlib.Path, errors: List[str]) -> Dict[str, Dict[str, str]]:
    pack: Dict[str, Dict[str, str]] = {}
    for dom in DOMAINS:
        fpath = lang_dir / f"{dom}.json"
        if not fpath.is_file():
            errors.append(f"Missing domain file: {fpath.relative_to(REPO_ROOT)}")
            pack[dom] = {}
            continue
        try:
            raw = json.loads(fpath.read_text(encoding="utf-8"))
        except Exception as exc:
            errors.append(f"Invalid JSON in {fpath.relative_to(REPO_ROOT)}: {exc}")
            pack[dom] = {}
            continue
        if not isinstance(raw, dict):
            errors.append(f"Top-level JSON is not object in {fpath.relative_to(REPO_ROOT)}")
            pack[dom] = {}
            continue
        cleaned: Dict[str, str] = {}
        for k, v in raw.items():
            if not isinstance(k, str) or not isinstance(v, str):
                errors.append(f"Non-string entry {k!r} in {fpath.relative_to(REPO_ROOT)}")
                continue
            if v.strip() == "":
                errors.append(f"Empty translation value for {k} in {fpath.relative_to(REPO_ROOT)}")
            cleaned[k] = v
        pack[dom] = cleaned
    return pack


def build_font_cmap(errors: List[str]) -> Set[int]:
    cmap: Set[int] = set()
    for fp in FONT_STACK:
        if not fp.is_file():
            errors.append(f"Missing font file in 8-font stack: {fp.relative_to(REPO_ROOT)}")
            continue
        tt = TTFont(str(fp))
        best = tt.getBestCmap()
        if best:
            cmap.update(best.keys())
        tt.close()
    return cmap


def check_ui_and_binary_guards(errors: List[str]) -> None:
    # Check binary Czech checks outside allowlisted files
    allow_cs_eq = {"lialo_i18n.gd", "lialo_theme.gd"}
    allow_compat_is_cs_var = {"cinematic_director.gd", "power_card_vfx_showcase.gd"}
    for gd in sorted(SCRIPTS_DIR.rglob("*.gd")):
        fname = gd.name
        lines = gd.read_text(encoding="utf-8").splitlines()
        for ln, line in enumerate(lines, 1):
            stripped = line.strip()
            if stripped.startswith("#"):
                continue
            if fname not in allow_cs_eq and fname not in allow_compat_is_cs_var:
                if re.search(r'(?:==|!=)\s*"cs"', stripped):
                    errors.append(f"Binary 'cs' comparison in {gd.relative_to(REPO_ROOT)}:{ln}: {stripped}")
            if re.search(r"\bif\s+cs\s+else\b", stripped):
                errors.append(f"Binary 'if cs else' in {gd.relative_to(REPO_ROOT)}:{ln}: {stripped}")
            if fname != "downpour_root.gd" and re.search(r"\b_is_cs\s*\(", stripped):
                errors.append(f"Legacy _is_cs() call in {gd.relative_to(REPO_ROOT)}:{ln}: {stripped}")
            elif fname == "downpour_root.gd" and not stripped.startswith("func _is_cs") and re.search(r"\b_is_cs\s*\(", stripped):
                errors.append(f"Legacy _is_cs() call in {gd.relative_to(REPO_ROOT)}:{ln}: {stripped}")

    # Hardcoded English UI guard on refactored 3D scripts
    for rel in ("scripts/ui/peddler_stall_3d.gd", "scripts/mp/mp_battle_table_3d.gd"):
        fpath = REPO_ROOT / rel
        if not fpath.is_file():
            errors.append(f"Missing expected refactored script: {rel}")
            continue
        txt = fpath.read_text(encoding="utf-8")
        if "LialoI18n.tr_key" not in txt:
            errors.append(f"{rel} does not reference LialoI18n.tr_key")
        for ln, line in enumerate(txt.splitlines(), 1):
            s = line.strip()
            if s.startswith("#"):
                continue
            m = re.search(r'\.(?:text|tooltip_text)\s*=\s*"([^"]+)"', s)
            if m:
                lit = m.group(1)
                # Allow pure symbols, pure format strings without English words, or explicit neutral tokens
                if re.search(r"[A-Za-z]{4,}", lit):
                    # Allow short formatting tokens like "[%s]" or "R1" or "HP"/"SH"; flag multi-letter English words not inside tr_key
                    if not re.fullmatch(r"(?:[A-Z0-9_%+\-*/.\[\]:\s·•←✕→×\n]+)", lit) or len(lit) >= 8 and " " in lit:
                        errors.append(
                            f"Possible unlocalized literal UI string in {rel}:{ln}: {s}"
                        )


def main() -> int:
    errors: List[str] = []
    if not I18N_DIR.is_dir():
        print(f"ERROR: Missing i18n directory: {I18N_DIR}")
        return 1

    locales = sorted(p.name for p in I18N_DIR.iterdir() if p.is_dir())
    if "uk" in locales:
        errors.append("Forbidden locale 'uk' present under assets/i18n/")
    req_locales = ("cs", "de", "en", "es", "fr", "ja", "ko", "pt_BR", "ru", "zh_CN") if "--require-all-10" in sys.argv else ("en", "cs")
    for req in req_locales:
        if req not in locales:
            errors.append(f"Required locale '{req}' missing under assets/i18n/")

    packs: Dict[str, Dict[str, Dict[str, str]]] = {}
    for loc in locales:
        packs[loc] = load_locale_pack(I18N_DIR / loc, errors)

    en_pack = packs.get("en", {})
    en_total = sum(len(en_pack.get(d, {})) for d in DOMAINS)
    if en_total < MIN_EN_KEYS:
        errors.append(f"Expected >= {MIN_EN_KEYS} EN keys, found {en_total}")

    # 100% key parity + placeholder parity for every locale vs 'en'
    for loc in locales:
        if loc == "en":
            continue
        loc_pack = packs[loc]
        for dom in DOMAINS:
            en_dom = en_pack.get(dom, {})
            loc_dom = loc_pack.get(dom, {})
            missing = set(en_dom.keys()) - set(loc_dom.keys())
            extra = set(loc_dom.keys()) - set(en_dom.keys())
            if missing:
                sample = sorted(missing)[:5]
                errors.append(f"{loc}/{dom}.json missing {len(missing)} keys (e.g. {sample})")
            if extra:
                sample = sorted(extra)[:5]
                errors.append(f"{loc}/{dom}.json has {len(extra)} extra keys (e.g. {sample})")
            for k in sorted(set(en_dom.keys()) & set(loc_dom.keys())):
                ev = en_dom[k]
                tv = loc_dom[k]
                en_named = set(NAMED_PH_RE.findall(ev))
                tv_named = set(NAMED_PH_RE.findall(tv))
                if en_named != tv_named:
                    errors.append(
                        f"Named placeholder mismatch {loc}/{dom}:{k}: en={sorted(en_named)} vs {loc}={sorted(tv_named)}"
                    )
                en_pct = PRINTF_PH_RE.findall(ev)
                tv_pct = PRINTF_PH_RE.findall(tv)
                if en_pct != tv_pct:
                    errors.append(
                        f"Printf placeholder mismatch {loc}/{dom}:{k}: en={en_pct} vs {loc}={tv_pct}"
                    )

    check_ui_and_binary_guards(errors)

    # Font glyph coverage check across all locales and domains
    cmap = build_font_cmap(errors)
    missing_glyphs: Dict[str, List[str]] = {}
    for loc in locales:
        for dom in DOMAINS:
            for k, val in packs[loc].get(dom, {}).items():
                for ch in val:
                    if not ch.isspace() and ord(ch) not in cmap:
                        missing_glyphs.setdefault(ch, []).append(f"{loc}/{dom}:{k}")
    if missing_glyphs:
        for ch, locs in sorted(missing_glyphs.items(), key=lambda kv: ord(kv[0])):
            errors.append(
                f"Missing font glyph U+{ord(ch):04X} ({ch!r}) in {len(locs)} strings (e.g. {locs[0]})"
            )

    print(f"[verify_i18n] Locales: {locales} | EN keys: {en_total}")
    for dom in DOMAINS:
        counts = ", ".join(f"{loc}:{len(packs[loc].get(dom, {}))}" for loc in locales)
        print(f"  {dom}: {counts}")

    if errors:
        print(f"[verify_i18n] FAILED with {len(errors)} error(s):")
        for e in errors:
            print(f"  ERR: {e}")
        return 1

    print("[verify_i18n] ALL CHECKS PASSED (0 errors, 100% key/placeholder parity, 100% glyph coverage).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
