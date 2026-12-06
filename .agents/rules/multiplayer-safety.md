---
trigger: glob
description: "Apply when reading, editing, or testing multiplayer authority, networking, transport, lobby, or 4-seat arena scripts."
globs: "scripts/mp/*.gd"
---

# Multiplayer & Network Safety Rules

1. **Host Authority Only (`MpAuthority`):** Clients send lightweight intents; the authoritative host validates every card play, draw, bribe, draft pick, and turn transition before broadcasting snapshots.
2. **Protocol Stability:** Do not break `MP_PROTOCOL_VERSION` (`MpConfig`), peer UID reconnection recovery, or `LIALO://<ip>:<port>/<code>` Invite URI parsing (`MpTransport`) without coordinated migration checks.
3. **4-Seat HUD & Camera Clearance:** Keep the local seat avatar hidden for tabletop camera clearance and keep 2D seat nameplates viewport-clamped across `1366×768`, `1920×1080`, and `3440×1440` (`MpBattleTable3D`).
4. **Honest Network Claims:** Treat localhost multi-peer runs as local functional verification only. Never report WAN, NAT traversal, or external Steamworks SDR transport as verified without genuine non-localhost tests.
5. **Mandatory MP Suites:** Run `verify_progression_mp.gd` and `verify_v041_mp_integrity.gd` (plus `verify_v042_world_identity.gd` when seat HUDs change) after any `scripts/mp/` edit.
