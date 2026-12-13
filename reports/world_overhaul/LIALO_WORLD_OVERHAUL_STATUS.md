# LIALO World & Globe Overhaul — Living Status Tracker

**Last Updated:** 2026-12-13  
**Baseline Commit:** `1f4bbdc` (`feat/post-merge-milestone-v051`)  
**Planning Branch:** `planning/world-globe-overhaul`

## Phase Matrix

| Phase | Name | Status | Verification Evidence |
|---|---|---|---|
| **Phase 0** | Full Project Audit & World Architecture | **Tested & Complete (Plan)** | Inspected `DownpourRoot`, `GlobalCampaignAtlas2D`, `RegionalMap25D`, `RegionalEnvDiorama25D`, `PirateOceanMap3D`, `CampaignEncounterAtlas`, `ResourceStreamer`, 25 `env_kits/*.glb`, shaders. |
| **Phase 1** | 3D Global Globe (`GlobalWorldGlobe3D`) | **Planned** | — |
| **Phase 2** | Cinematic Regional Travel (`GlobeTravelTransition`) | **Planned** | — |
| **Phase 3** | Streaming & Tiered Caching (`WorldResourceManager`) | **Planned** | — |
| **Phase 4** | Ancient Egypt Vertical Slice (`antika`, 10 encounters) | **Planned** | — |
| **Phase 5** | Remaining 4 Regions (`rim`, `stredovek`, `objavy`, `prohibicia`, 40 encounters) | **Planned** | — |
| **Phase 6** | Shared Campaign HUD (`CampaignHudCommon`) | **Planned** | — |
| **Phase 7** | Narrative Continuity & Comic Pilot (`CampaignNarrativeDirector`) | **Planned** | — |
| **Phase 8** | Full World QA, Dual-Res Captures & Performance Sign-Off | **Planned** | — |

## 50-Encounter Preservation Status
- **Ancient Egypt (`antika`):** 10/10 encounters preserved in `CampaignEncounterAtlas` (`ANT_01_ABU_SIMBEL`..`ANT_10_*`) — awaiting Phase 4 `EncounterLocation3D` world vignettes.
- **Imperial Rome (`rim`):** 10/10 preserved — awaiting Phase 5.
- **Medieval Europe (`stredovek`):** 10/10 preserved — awaiting Phase 5.
- **Age of Piracy (`objavy`):** 10/10 preserved in `PirateOceanMap3D` — awaiting Phase 5/6 shared HUD & transition integration.
- **Prohibition America (`prohibicia`):** 10/10 preserved — awaiting Phase 5.
