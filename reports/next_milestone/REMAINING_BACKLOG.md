# LIALO Remaining Backlog & Release Gate Action Items

Items below are ordered by commercial release impact ahead of `main` merge approval and `v0.5.0+` packaging.

| Priority | Item | Category | Owner / Dependency | Notes |
|---|---|---|---|---|
| **P0** | **Live Foreground Human Desktop Playtest** | Human QA | Owner / Playtesters | Exercise `Main Menu -> Tutorial 1–4 -> Practice Duel -> Deck Builder -> Global Atlas -> Regional Maps -> Battle -> Shop -> Act VI` with mouse/controller in foreground desktop Windows build (`build/`). |
| **P0** | **Human Artist Paint-Over Wave 1 & Dark Comic Replacements** | Art Integration | Human Artist + Owner | Redraw/paint-over `7` `HIGH`-severity underexposed comic plates (`COMIC_ERA5_INTRO p1/p2`, `COMIC_EPILOGUE_THRONE p1`, `COMIC_CITY_VENICE p2`, `COMIC_CITY_ALCATRAZ p2`, `COMIC_EPILOGUE_DEATH p3`, `COMIC_ERA2_WIN p3`) + Wave 1 symmetrical/smooth characters (`exp_zdislava`, `exp_tommy_twohats`, `exp_vexillus`, `exp_vaelen`, `exp_unnamed_scribe`, `antika_hypatia`, `stredovek_enrico`), preserving `768×1024` 4-layer cuts. |
| **P1** | **Card Suit Production Swap (`Zaluď`, `Zeleň`, `Červeň`, `Guľa`)** | Art Integration | Owner / Art | Integrated in `2dc113b` (`assets/ui/suits/` + `docs/art_review/suits/index.md`); retain final aesthetic sign-off during live foreground playtest. |
| **P1** | **Cross-Machine WAN Multiplayer Test** | Network QA | Owner + 2nd Machine / Peer | Validate `LIALO://` host/client sessions over real NAT/internet across `FFA`, `TEAM_2V2`, `KING_OF_TABLE`, and `COOP_RAID` (currently verified headless/localhost only). |
| **P1** | **Steamworks Partner Onboarding & Native GodotSteam** | Publishing | Owner / Steamworks | Complete Steamworks AppID assignment, tax verification, and native GodotSteam GDExtension packaging before integrating untracked `scripts/core/steam_service.gd` / `tools/verify_steam_service.gd`. |
| **P2** | **Wave 2 Core Character Polish** | Art Polish | Human Artist | Reduce smooth gradient plastic areas (`35%–52%`) and add uneven `#120D08` woodcut cross-hatching on `theodoric`, `antika_ramesses`, `rim_crixus`, `rim_caesar`, `rim_flavius`, `stredovek_karel`, `prohibicia_capone`, `prohibicia_nitti`. |
| **Done** | **Update Legacy `verify_master_overhaul.gd`** | Test Debt | Engineering | Repaired Group 4 (`turn_score_history` / clean HUD) & Group 6 (4-layer 2.5D Theodoric rig + 3D GLB fallback); verified `EXIT=0` and re-enabled (`confirmed_headless: true`) in `tools/run_all_verifiers_headless.gd` alongside the 3 World Overhaul suites. |
