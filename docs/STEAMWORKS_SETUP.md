# LIALO — Steamworks P2P & 1v1 Matchmaking Setup Guide

LIALO already includes `SteamMpBridge` (`scripts/mp/steam_mp_bridge.gd`) and dual-transport support in `MpNetwork` (`scripts/mp/mp_network.gd`). When `GodotSteam` is not installed locally, the game automatically falls back to LAN/VPN (`ENetMultiplayerPeer`) and Smart Bot 1v1 practice without errors.

## Enabling Live Steam 1v1 Invites & Online Matchmaking

1. **Download GodotSteam GDExtension (Godot 4.7 compatible):**
   - Grab the GodotSteam GDExtension release matching Godot `4.7.x` (`win64` + Steamworks SDK redistributable `steam_api64.dll`).
2. **Install into `addons/godotsteam/`:**
   - Place the `.gdextension` manifest and platform binaries under `res://addons/godotsteam/`.
   - Copy `steam_api64.dll` next to the exported `LIALO.exe` (and in the Godot editor folder for local testing).
3. **App ID for Testing vs Release:**
   - For local Spacewar testing, create `steam_appid.txt` containing `480` next to `project.godot` / `LIALO.exe` (do not ship `480` in final Steam depot; replace with LIALO's real Steam App ID in `SteamMpBridge.init_steam(APP_ID)`).
4. **How it works at runtime:**
   - **Private 1v1:** `SteamMpBridge.create_private_1v1_lobby()` creates a `FRIENDS_ONLY` 2-player Steam Lobby and opens the Steam Invite Overlay. Friends join via Steam Chat using Valve SDR Relay (`SteamMultiplayerPeer`) — zero port forwarding or Hamachi needed.
   - **Random 1v1 Online:** `SteamMpBridge.start_random_1v1_matchmaking()` searches `PUBLIC` Steam Lobbies filtered by `game=LIALO`, `proto`, `mode`, and ELO window (`±150` → `±400` → Any). If no opponent is found within 30s, the UI offers a 1-click Smart Bot duel.
