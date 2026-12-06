---
name: decision-log-and-project-memory
description: Validates unfamiliar technical APIs/references from primary docs and maintains LIALO architectural decision records, project context snapshots, and deferred backlogs.
---

# Decision Log, Research Validation & Project Memory

## When to Use
- Before implementing unfamiliar Godot 4.7 APIs, Antigravity schemas, shaders, or third-party integrations.
- After any durable architectural, art, audio, or scope decision that future agents must remember.
- Updating deferred tasks (`NEVER_GET_TO_BACKLOG.md`) or project snapshots (`PROJECT_CONTEXT.md`).

## When NOT to Use
- Ephemeral debugging notes or chat-only observations that have no lasting project impact.

## LIALO Context & Key Files
- [`DECISION_LOG.md`](../../../docs/ai-studio/DECISION_LOG.md)
- [`PROJECT_CONTEXT.md`](../../../docs/ai-studio/PROJECT_CONTEXT.md)
- [`NEVER_GET_TO_BACKLOG.md`](../../../docs/ai-studio/NEVER_GET_TO_BACKLOG.md)

## Workflow
1. **Verify Unfamiliar Facts First:** Inspect installed engine behavior, repository source, or official docs (`antigravity.google/docs/*.md`, Godot docs) before assuming flags or schemas. Never invent undocumented APIs.
2. **Check Existing ADRs:** Search `DECISION_LOG.md` so new work never contradicts `ADR-001`..`ADR-008` silently.
3. **Record New ADRs Concisely:** Document Date, Decision, Alternatives, Trade-offs, Affected Systems, and Status using the ADR template — never dump raw transcripts.
4. **Sync Snapshots & Deferrals:** Update `PROJECT_CONTEXT.md` on version/branch/architecture shifts and log non-urgent items in `NEVER_GET_TO_BACKLOG.md` rather than silently expanding active task scope.

## Decision Criteria & Quality Checklist
- [ ] Every external API/schema cited was directly inspected in official docs or tested locally.
- [ ] New ADR explains *alternatives rejected* and *trade-offs*, not just the final outcome.
- [ ] `python tools/validate_ai_studio.py` passes cleanly after docs edits.

## Verification & Expected Output
- Updated `DECISION_LOG.md` / `PROJECT_CONTEXT.md` / `NEVER_GET_TO_BACKLOG.md` with verified links and concise change summary.
