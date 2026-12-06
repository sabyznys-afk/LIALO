---
name: multiplayer-and-network-engineering
description: Governs LIALO multiplayer (FFA, 2v2 Tavern Pact, King of the Table, Co-op Seal Raid), authoritative host RPC validation in MpAuthority, ENet/LIALO:// transport, and 4-seat arena HUDs.
---

# Multiplayer & Network Engineering

## When to Use
- Modifying `scripts/mp/` files (`MpAuthority`, `MpNetwork`, `MpTransport`, `MpBattleTable3D`, `MpLobbyOverlay`, `MpConfig`, `MpHistory`) or integrating multiplayer features from `future-update`.

## When NOT to Use
- Single-player campaign stops or offline Tutorial Academy duels.

## LIALO Context & Key Files
- Server authority & net: `scripts/mp/mp_authority.gd`, `scripts/mp/mp_network.gd`, `scripts/mp/mp_transport.gd` (`LIALO://<ip>:<port>/<code>`), `scripts/mp/mp_config.gd` (`MP_PROTOCOL_VERSION`)
- UI & arena: `scripts/mp/mp_battle_table_3d.gd` (`_seat_nameplates`), `scripts/mp/mp_lobby_overlay.gd`, `scripts/mp/mp_history.gd`

## Workflow
1. **Keep Host Authoritative (`MpAuthority`):** Validate all plays, draws, bribes, drafts, passive triggers, and reconnect snapshots host-side; treat client RPC payloads as untrusted requests.
2. **Preserve Protocol & Reconnect Safety:** Maintain `MP_PROTOCOL_VERSION` checks, peer UID session binding, and clean mid-match disconnect/rejoin recovery across all 4 MP modes.
3. **Guard Seat Clearance & HUDs:** Keep the local camera seat (`my_seat = 0`) hidden cleanly and verify 2D viewport-clamped `_seat_nameplates` across `1366×768`, `1920×1080`, and `3440×1440`.
4. **Report Honest Test Scope:** Label headless multi-peer / localhost tests strictly as local authority verification — never claim remote NAT/WAN or Steamworks relay works unless actually tested between distinct machines/endpoints.

## Decision Criteria & Quality Checklist
- [ ] All 4 modes (FFA, 2v2 Pact, King of the Table, Co-op Seal Raid) validate cleanly.
- [ ] Rejects invalid client moves without state desync.

## Verification & Expected Output
- Run `verify_progression_mp.gd`, `verify_v041_mp_integrity.gd`, `verify_audio_mix.gd` (`MpLobbyOverlay` checks), and `verify_v042_world_identity.gd` (`MpBattleTable3D` nameplates).
