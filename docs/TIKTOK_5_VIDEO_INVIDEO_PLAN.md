# LIALO — Master Plán 5 TikTok Videí na živých `invideo` timelinech (`EN`, bez Wishlist CTA)

> **Projekt v `invideo`:** https://invideo.io/@arnot-431844/lialo-5-tiktok-videos-en (`0.0` kreditů spotřebováno)  
> **Formát:** `1080 × 1920` (9:16), `30 fps`, H.264 + AAC stereo, `-14 LUFS`, **bez vodoznaku**  
> **Režim:** Lokální neurální AI hlas (`edge-tts`) + reálné RTX 4060 záběry ze hry + vlastní meme intro klipy + kompletní střih, keyframované zoomy, transitions, adjustment color grade (`TavernLook`), `voice_eq` + `compressor` + sidechain `ducker` a `-1.0 dBTP` limiter přímo na **5 živých `invideo` timelinech** + finální export `1080×1920`.  
> **Pravidlo:** Zero Steam Wishlist CTA — čistý organický indie devlog & zapojení v komentářích.

---

## 📊 Přehled 5 videí & Finální exporty

| # | Finální MP4 (`social_output/invideo_tiktok/`) | Délka / Velikost | Živý `invideo` Edit (Timeline) | Export URL | Závěrečné CTA |
|---|---|---|---|---|---|
| **V1** | `01_lialo_what_if_uno_roguelike.mp4` | `30.90 s` / `56.5 MB` | [seq-1.1](https://invideo.io/@arnot-431844/lialo-5-tiktok-videos-en/tree/main/seq-1.1) | [seq-60.1](https://invideo.io/@arnot-431844/lialo-5-tiktok-videos-en/notebook/seq-60.1) | *„Would you survive Act I?“* |
| **V2** | `02_lialo_one_card_hijacks_table.mp4` | `30.27 s` / `60.3 MB` | [seq-2.1](https://invideo.io/@arnot-431844/lialo-5-tiktok-videos-en/tree/main/seq-2.1) | [seq-61.1](https://invideo.io/@arnot-431844/lialo-5-tiktok-videos-en/notebook/seq-61.1) | *„15 Cards. Pick 1.“* |
| **V3** | `03_lialo_caesar_and_capone.mp4` | `39.57 s` / `77.6 MB` | [seq-3.1](https://invideo.io/@arnot-431844/lialo-5-tiktok-videos-en/tree/main/seq-3.1) | [seq-63.1](https://invideo.io/@arnot-431844/lialo-5-tiktok-videos-en/notebook/seq-63.1) | *„Who's beating you first?“* |
| **V4** | `04_lialo_meme_cozy_vs_capone.mp4` | `16.77 s` / `22.9 MB` | [seq-4.1](https://invideo.io/@arnot-431844/lialo-5-tiktok-videos-en/tree/main/seq-4.1) | [seq-62.1](https://invideo.io/@arnot-431844/lialo-5-tiktok-videos-en/notebook/seq-62.1) | *„Very cozy. 10/10.“* |
| **V5** | `05_lialo_meme_dev_brain_3am.mp4` | `22.57 s` / `29.1 MB` | [seq-5.1](https://invideo.io/@arnot-431844/lialo-5-tiktok-videos-en/tree/main/seq-5.1) | [seq-64.1](https://invideo.io/@arnot-431844/lialo-5-tiktok-videos-en/notebook/seq-64.1) | *„Scope creep? Never heard of her.“* |

---

## 🎙️ Skripty, Audio Architektura & `invideo` Timeline Struktura

Na všech 5 `invideo` timelinech dodržujeme jednotnou profesionální architekturu vrstev:
- **Video Track 1 (`Footage`):** Reálné `1080×1920` klipy časované přesně podle délek z `voice_manifest.json` + **speed ramp (`retime`)** na vrcholném úderu Power karet a **keyframované push-iny (`zoom_x` = `zoom_y`)** na pointy.
- **Video Track 2 (`Grade`):** Adjustment vrstva sjednocující černé body a teplý dřevorytový kontrast (v Meme #4 kontrastně světlý pastel v prvních 5s → temná gotická krčma po dropu).
- **Video Track 3 (`Titles`):** Pouze krátká úderná hesla na zdůrazněná slova (nikdy celý přepis hlasu) v TikTok Safe Zone + čisté `LIALO` zakončení.
- **Audio Busses:**
  - `Dialogue`: `voice_eq` + lehký `compressor` (sidechain master zdroj).
  - `Music`: LIALO BGM / stock hudba se sidechain `ducker` efektem + záměrná **0.35s hudební pauza / ticho** před hlavním odhalením.
  - `SFX`: Chirurgicky umístěné ElevenLabs SFX (`sfx_power_*`, `sfx_bankai_ignite`, `sfx_card_slam`, `sfx_comic_wooden_slam`, `sfx_relic_soul_bell`) o 1–2 snímky před střihem (`J-cut`).
  - Hlavní výstup: `limiter` na `-1.0 dBTP`.

---

## 📋 Hotové TikTok Popisky & Hashtagy (English, k publikaci)

### V1 — *What If Uno Was a Dark Roguelike?*
> Remember Uno? Now imagine playing it for your soul against Julius Caesar and Al Capone 💀🃏  
> Match suits, stack +2 Sevens, fill the Golden Chalice — then drop a 3D Power Card that hijacks the entire tavern.  
> **Would you survive Act I? 👇**  
> #indiegame #roguelike #deckbuilder #gamedev #godotengine #cardgame #darkfantasy #lialo

### V2 — *One Card Hijacks the Entire 3D Tavern*
> Why settle for tiny card sparkles when one card can freeze the entire room or summon a Blood Chalice? 🩸🪞  
> A quick breakdown of 4 of our 15 True-3D Power Cards in **LIALO**.  
> **Which one is an instant pick for your deck? 👇**  
> #gamedev #indiegame #deckbuilder #roguelike #godot #3d #indiedev #cardbattler

### V3 — *Julius Caesar to Al Capone*
> Pharaoh Ramesses II ➔ Julius Caesar ➔ King Charles IV ➔ Pirate Queen Anne Bonny ➔ Al Capone in 1929 Chicago.  
> All sculpted in woodcut 3D with 22 hand-inked motion-comic scenes — built by a 2-person indie team ✍️⚔️  
> **Who are you losing to first? 👇**  
> #indiegame #gamedev #woodcut #darkfantasy #roguelike #godotengine #3dart #indiedev

### V4 — *Cozy Card Game Pitch vs. Reality (Meme)*
> "Yeah bro just a chill cozy little tavern card game, super relaxing..." 💀🔥  
> Day 215 of indie dev and somehow you're fighting Al Capone while the table is on fire. Very cozy. 10/10.  
> #gamedev #indiedev #indiegames #gamedevhumor #roguelike #cardgame #godot

### V5 — *My Brain at 3 AM (Scope Creep Meme)*
> Keeping the scope small lasted roughly 4 hours before we added 109 secret menu animations and 15 3D tavern ultimates 😭🃏  
> Any other devs guilty of this? 👇  
> #indiedev #gamedev #gamedevlife #programminghumor #godotengine #indiegame #scopecreep
