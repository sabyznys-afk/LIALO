---
name: localization-and-accessibility
description: Manages LIALO's 10-language localization pipeline (extract_i18n, verify_i18n --require-all-10), font fallbacks (CJK/Cyrillic/symbols), text overflow prevention, and accessibility toggles.
---

# Localization & Accessibility

## When to Use
- Adding or modifying player-facing strings across GDScript (`_tr`, `tr_text`, `tr_field`) or JSON translation files (`assets/i18n/`), checking CJK/Russian/German UI fit, or updating `Large Text` / `Colorblind Suits` / `Reduced Motion`.

## When NOT to Use
- Internal log-only debug messages or game math tuning with zero player-visible text.

## LIALO Context & Key Files
- Engine & packs: `scripts/core/lialo_i18n.gd`, `assets/i18n/{cs,de,en,es,fr,ja,ko,pt_BR,ru,zh_CN}/{ui,catalog,story}.json`, `docs/I18N_GLOSSARY.md`
- Tooling: `python tools/extract_i18n.py`, `python tools/verify_i18n.py --require-all-10`
- Fonts & access toggles: `scripts/ui/lialo_theme.gd` (`NotoSerifSC/JP/KR`, `NotoSansSymbols2-Regular.ttf`), `scripts/lobby_options_3d.gd`

## Workflow
1. **Use Literal Extractable Helpers:** Write new copy using `_tr("EN", "CS")` or `LialoI18n.tr_text("EN", "CS", lang)` or dictionary pairs (`tr_field`) so `tools/extract_i18n.py` captures keys reliably.
2. **Enforce Glyph & Placeholder Hygiene:** Preserve `%d`, `%s`, `%%`, key labels (`[W]`, `[S]`, `[E]`), and use bundled symbols (`✦`, `★`, `✓`, `▸`, `♥`, `♠`, `♣`, `♦`, `⚔`) instead of unbundled emojis.
3. **Extract & Translate All 8 Non-EN/CS Locales:** Run `python tools/extract_i18n.py`, translate every missing key accurately into `de, es, fr, ja, ko, pt_BR, ru, zh_CN` respecting `I18N_GLOSSARY.md`, and prune obsolete keys.
4. **Verify Runtime Layout & Fonts:** Run `verify_i18n.py --require-all-10`, plus `verify_i18n_ui.gd` and `verify_i18n_runtime.gd` to catch overflow in long German/Russian labels or CJK fallback issues.

## Decision Criteria & Quality Checklist
- [ ] `verify_i18n.py --require-all-10` exits `0` (`0` missing keys, `0` placeholder/glyph mismatches).
- [ ] Long `de`/`ru`/`zh_CN` buttons fit cleanly at `1366×768` and under `set_large_text_mode(true)`.

## Verification & Expected Output
- Execute `extract_i18n.py`, `verify_i18n.py --require-all-10`, `verify_i18n_ui.gd`, and `verify_i18n_runtime.gd` and report exact key counts and exit codes.
