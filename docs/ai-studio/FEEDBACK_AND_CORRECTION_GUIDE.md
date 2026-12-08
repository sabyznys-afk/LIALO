# LIALO — Feedback & Correction Guide

Use this 5-step protocol whenever an output, design decision, generated asset, or bug fix misses the mark. Never slap a hasty symptom patch onto an unexamined mistake.

---

## 5-Step Root-Cause & System Learning Loop

### 1. WHAT IS OFF?
State precisely what diverged from expectation (e.g., *"Top banner disappeared in 1.45s before the player finished reading"* or *"Generated bust has horizontal desk wings extending into alpha margin"*).

### 2. WHY DOES IT MATTER?
Identify the player impact or artistic/engineering consequence (e.g., *players guess blindly instead of learning*, *cutout overlaps table cards*).

### 3. WHAT SHOULD GOOD LOOK LIKE?
Convert the critique into observable acceptance criteria (e.g., *duration scales dynamically by character count or waits for `Continue`; clean `768×1024` vertical silhouette with `0` horizontal wings*).

### 4. WHAT CAUSED THE FAILURE?
Diagnose which failure class triggered the miss:
- **Missing project context** -> missing facts in `PROJECT_CONTEXT.md` or specialist `references/`.
- **Wrong assumption** -> assumed instead of checking source/tests/screenshots.
- **Weak implementation / symptom patch** -> fixed symptom without checking state machine or callers.
- **Bad art / design choice** -> skipped contact-sheet comparison or anti-AI quality gate.
- **Missing or wrong Skill / Rule activation** -> Rule `description` or Skill triggers were too vague.
- **Conflicting instructions** -> contradiction between two rules or outdated docs.
- **Insufficient verification** -> tested only via headless script when GPU/UI/input inspection was required.

### 5. CORRECT THE SYSTEM (Without Bloating Global Rules)

| Learning Type | Where It Belongs | Do NOT Put It Here |
| :--- | :--- | :--- |
| Repeatable multi-step check or pitfall | Update the relevant `.agents/skills/<name>/SKILL.md` | Not `AGENTS.md` |
| Hard file-pattern invariant | Update matching `.agents/rules/*.md` | Not unrelated skills |
| Permanent architectural / creative tradeoff | Add an ADR in [`DECISION_LOG.md`](DECISION_LOG.md) | Not temporary notes |
| Automated regression risk | Add assertion in `tools/verify_*.gd` or `validate_ai_studio.py` | Not human memory |
| One-off task detail | Fix the task deliverable directly only | Nowhere permanent |
