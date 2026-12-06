---
trigger: glob
description: "Apply when adding or editing player-facing strings in GDScript or touching JSON files under assets/i18n/."
globs: "assets/i18n/**/*.json, scripts/**/*.gd"
---

# Localization & Bundled Font Rules

1. **No Hardcoded UI Copy:** Route all player-facing text through `LialoI18n` helpers (`_tr("EN", "CS")`, `LialoI18n.tr_text(..., lang)`, or `LialoI18n.tr_field(dict, "en_key", "cs_key", lang)`) so `tools/extract_i18n.py` captures string literals cleanly.
2. **Preserve Placeholders:** Keep `%d`, `%s`, `%%`, `[W]`, `[S]`, `[E]`, and suit symbols (`♥`, `♦`, `♣`, `♠`) identical across all translations.
3. **Bundled Font Glyph Safety:** Never insert unbundled emoji glyphs (e.g., `💡`) into UI strings; use verified bundled ornaments (`✦`, `★`, `✓`, `▸`, `♥`, `♠`, `♣`, `♦`, `⚔`, `☠`, `🛡`, `—`) tested by `tools/verify_i18n.py`.
4. **All 10 Locales Mandatory:** Whenever UI/catalog/story strings change, sync all 10 locales (`cs, de, en, es, fr, ja, ko, pt_BR, ru, zh_CN`) and verify `python tools/verify_i18n.py --require-all-10` exits `0`, plus check `verify_i18n_ui.gd` and `verify_i18n_runtime.gd` when layout lengths shift.
5. **Respect Accessibility Modes:** Preserve `Reduced Motion` (`UiMotion`), `Large Text`, and `Colorblind Suits` across all new widgets.
