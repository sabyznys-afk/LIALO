# LIALO — Team Collaboration & Parallel Integration Protocol

Governs coordination between the primary developer, the external contributor (friend), and AI subagents/parallel branches across LIALO.

---

## 1. Branch Topology & Roles

| Branch / Tag | Purpose | Owner | Mutability Rules |
| :--- | :--- | :--- | :--- |
| `main` | Stable released baseline (`v0.4.3`) | Primary Lead | Merge only verified releases |
| `fix/v0.4.3.1-tutorial-recovery` | Verified `v0.4.3.1` Tutorial Recovery & `v0.5.0` planning docs | Primary Lead / Agent | Keep `v0.4.3.1` intact |
| `future-update` | Parallel teammate features (MP Draft, Passives, Steam 1v1, Ranked) | Friend Contributor | **Read-only source** until triaged — never overwrite blindly |
| `integration/v050-friend-updates` | Staging branch for selective cherry-picks/merges from `future-update` | Integration Lead / Agent | Rebase/merge -> test -> promote |
| `release/v0.5.0-visual-renaissance` | Primary `v0.5.0` visual transformation stream | Creative Director / Agent | Integrates approved Phases 0–10 |

---

## 2. Parallel Workstream Ownership Matrix

Never assign two contributors or subagents to edit the same high-churn file concurrently:

| High-Risk Shared File | Exclusive Owner Rule | Safe Separation Pattern |
| :--- | :--- | :--- |
| `scripts/battle_table_3d.gd` | One editor at a time | Extract new helpers into `scripts/battle/*.gd` modules |
| `scripts/downpour_root.gd` | Integration Lead / one editor | Keep feature logic in child modals/directors, wire 3-line hooks |
| `scripts/lialo_catalog.gd` | Schema owner / append-only review | Use new data modules (`CampaignStopProfiles`, `CampaignExpansionData`) |
| `assets/i18n/*/*.json` | Generated/merged sequentially | Add code `_tr(...)` calls first, then run `extract_i18n.py` + translate once |
| `build/windows/*` | Release Lead only | Never overwrite older `v0.4.*` release EXEs |

---

## 3. Incoming Friend Mini-Update Ledger (`FRIEND_INTEGRATION_PLAN.md` Seed)

Before integrating `future-update` commits (currently ahead of `main` at `5c53667` / `73d162f` / `ee40882`), log every feature using this schema inside `FRIEND_INTEGRATION_PLAN.md` during Phase 0/5:

| Field | Requirement |
| :--- | :--- |
| **Feature ID & Name** | e.g., `FR-001: MP Draft (Triple/Mega)` |
| **Author & Source Branch** | Contributor name + exact branch (`future-update`) |
| **Source Commit Hash** | Exact 7+ char SHA (never cherry-pick undocumented commits) |
| **Changed Files & Dependencies** | Full `git diff --name-only` inventory |
| **v0.5.0 Disposition** | `INCLUDE_IN_V050` \| `MERGE_BUT_DEFER` \| `KEEP_OUTSIDE_V050` \| `PENDING_EXTERNAL_DELIVERY` |
| **Verification & Status** | Exact `verify_*.gd` suites run after merge |

---

## 4. Merge & Conflict Resolution Rules

1. **Inspect First:** Run `git log --oneline main..future-update` and `git show <hash> --stat` before touching anything.
2. **Preserve Both Contributors:** Semantic merge / cherry-pick onto `integration/v050-friend-updates`; keep friend's non-conflicting gameplay/MP additions cleanly alongside local UX/art polish (`v0.4.3` / `v0.4.3.1` / `v0.5.0` wins on duplicate UI or asset conflicts per user rule).
3. **Refresh Class Cache:** After any pull/merge introducing `class_name`, run Godot `--headless --import` if type errors appear (discard unrelated `*.import` churn).
4. **Post-Merge Gate:** Every merged commit must pass affected `tools/verify_*.gd` suites and `tools/verify_i18n.py --require-all-10` under `LIALO_TEST_PROFILE_DIR`.
5. **External Delivery Blockers:** If teammate code is not yet pushed, mark `PENDING_EXTERNAL_DELIVERY` and keep executing independent `v0.5.0` milestones — never wait idly or fabricate merges.
