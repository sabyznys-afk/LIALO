---
trigger: model_decision
description: "Apply when modifying gameplay combat rules, encounter modifiers, campaign state, SaveStore persistence, or launching Godot tests and exports."
---

# Gameplay & Save Safety Rules

1. **Test Profile Isolation:** Set `LIALO_TEST_PROFILE_DIR` to a scratch directory before every Godot test, GPU capture, or smoke-launch EXE check. Never read/write real user saves under `%APPDATA%\Godot\app_userdata\LIALO — Fujira Studios\`.
2. **Save Compatibility:** Preserve `SAVE_SCHEMA_VERSION = 3`, `.bak` automatic recovery, and idempotent migration paths in `scripts/core/save_store.gd` and `scripts/lialo_catalog.gd`.
3. **Rule Integrity:** Preserve *Prší* core rules (`ScoringEngine`, `BattleRulesEngine`), all 17 `EncounterRulesEngine` rules, `EncounterIntegrityResolver` win-condition resolution, 20 campaign stops (`CampaignStopProfiles`), 12 side contracts, 14 tavern events, and 3 Act VI endings unless an authorized brief modifies one.
4. **Tutorial Isolation Guardrail:** Never let tutorial step locks (`tutorial_mode`, `tutorial_step`) leak into normal Campaign duels, Multiplayer, or `PRACTICE_DUEL` (`is_practice_duel = true` uses clean Theodoric rules).
5. **Preserve Legacy Builds:** Never overwrite or delete prior `build/windows/v0.4.*` release executables.
