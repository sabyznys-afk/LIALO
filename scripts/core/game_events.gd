extends Node
## Global typed Event Bus for LIALO scene/system communication.
## Decouples HUDs, Audio, Save persistence, and gameplay state transitions.

@warning_ignore("unused_signal")
signal options_changed(opts: Dictionary)
@warning_ignore("unused_signal")
signal language_changed(lang_code: String)
@warning_ignore("unused_signal")
signal audio_settings_changed(opts: Dictionary)
@warning_ignore("unused_signal")
signal profile_saved(profile: Dictionary)
@warning_ignore("unused_signal")
signal screen_changed(prev_state: int, next_state: int)
@warning_ignore("unused_signal")
signal battle_started(era_id: String, stage_idx: int)
@warning_ignore("unused_signal")
signal battle_finished(won: bool, details: Dictionary)
@warning_ignore("unused_signal")
signal sfx_requested(key: String, vol_db: float, pitch: float)
