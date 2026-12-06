---
trigger: model_decision
description: "Apply when writing task summaries, completion reports, playtest guides, ADRs, or updating docs/ai-studio/ memory files."
---

# Documentation & Review Output Rules

1. **Use the 5-Section Executive Format:** Start substantial task completions with **1. STATUS**, **2. WHAT NEEDS MY ATTENTION**, **3. WHAT CHANGED**, **4. VERIFICATION**, **5. REMAINING ISSUES** ([`docs/ai-studio/OUTPUT_AND_REVIEW_STANDARD.md`](../../docs/ai-studio/OUTPUT_AND_REVIEW_STANDARD.md)).
2. **Clickable Repository Links:** Format every mentioned file path cleanly as a clickable `file:///` Markdown link using forward slashes.
3. **No Fabrication or History Rewriting:** Quote only directly observed paths, symbols, counts, hardware, and timings. Preserve historical release reports (`LIALO_*_REPORT.md`) untouched.
4. **Update Studio Memory Responsibly:** Record permanent architectural/design decisions in `docs/ai-studio/DECISION_LOG.md`, deferred tasks in `docs/ai-studio/NEVER_GET_TO_BACKLOG.md`, and system snapshots in `docs/ai-studio/PROJECT_CONTEXT.md` without duplicating bulky logs.
5. **Preserve Existing Comments/Docstrings:** Keep unrelated comments and docstrings intact in modified files.
