#!/usr/bin/env python3
"""Validate LIALO AI Studio customization architecture, schemas, links, and duplication budgets.

Read-only validator checking AGENTS.md, GEMINI.md, .agents/hooks.json,
.agents/rules/*.md, .agents/skills/*/SKILL.md (+ references), and docs/ai-studio/*.md
against Antigravity customization limits and LIALO structure rules.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

VALID_RULE_TRIGGERS = {"always_on", "model_decision", "glob", "manual"}
MAX_RULE_BYTES = 24_000
MAX_SKILL_BODY_BYTES = 24_000
MAX_SKILL_LINES = 800
MAX_ALWAYS_ON_TOKENS_EST = 20_000
SKILL_NAME_RE = re.compile(r"^[a-z0-9][a-z0-9._-]*$")
MD_LINK_RE = re.compile(r"(?<!\!)\[[^\]]+\]\(([^)]+)\)")

REQUIRED_STUDIO_DOCS = [
    "AI_STUDIO_ARCHITECTURE.md",
    "PROJECT_CONTEXT.md",
    "DECISION_LOG.md",
    "TASK_BRIEF_TEMPLATE.md",
    "FEEDBACK_AND_CORRECTION_GUIDE.md",
    "OUTPUT_AND_REVIEW_STANDARD.md",
    "NEVER_GET_TO_BACKLOG.md",
    "TEAM_COLLABORATION_PROTOCOL.md",
]


def parse_frontmatter(text: str) -> tuple[dict[str, str] | None, str, list[str]]:
    """Parse leading YAML frontmatter without external PyYAML dependency."""
    errors: list[str] = []
    normalized = text.replace("\r\n", "\n")
    if not normalized.startswith("---\n"):
        return None, normalized, errors
    end_idx = normalized.find("\n---\n", 4)
    if end_idx == -1:
        if normalized.endswith("\n---"):
            end_idx = len(normalized) - 4
        else:
            errors.append("Unclosed YAML frontmatter delimiter '---'")
            return None, normalized, errors
    raw_yaml = normalized[4:end_idx]
    body = normalized[end_idx + 5 :] if end_idx + 5 <= len(normalized) else ""
    meta: dict[str, str] = {}
    current_key: str | None = None
    for line in raw_yaml.splitlines():
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        if line.startswith((" ", "\t")) and current_key is not None:
            meta[current_key] = (meta[current_key] + " " + line.strip()).strip()
            continue
        if ":" not in line:
            errors.append(f"Malformed frontmatter line: {line!r}")
            continue
        k, v = line.split(":", 1)
        k = k.strip()
        v = v.strip()
        if (v.startswith('"') and v.endswith('"')) or (v.startswith("'") and v.endswith("'")):
            v = v[1:-1]
        elif v in (">", ">-", "|", "|-"):
            v = ""
        meta[k] = v
        current_key = k
    return meta, body, errors


def check_links(md_path: Path, text: str) -> list[str]:
    """Verify all relative local markdown links in a file resolve cleanly."""
    broken: list[str] = []
    # Strip fenced code blocks so template placeholders aren't treated as live links
    cleaned = re.sub(r"```.*?```", "", text, flags=re.DOTALL)
    for target in MD_LINK_RE.findall(cleaned):
        t = target.strip()
        if not t or t.startswith(("#", "http://", "https://", "mailto:", "file://")):
            continue
        t_no_anchor = t.split("#", 1)[0].strip()
        if not t_no_anchor:
            continue
        resolved = (md_path.parent / t_no_anchor).resolve()
        if not resolved.exists():
            broken.append(f"{md_path.relative_to(ROOT).as_posix()}: broken link -> {t}")
    return broken


def shingle_words(text: str, n: int = 6) -> set[tuple[str, ...]]:
    cleaned = re.sub(r"```.*?```", " ", text, flags=re.DOTALL).lower()
    words = re.findall(r"[a-z0-9_]+", cleaned)
    if len(words) < n:
        return set()
    return {tuple(words[i : i + n]) for i in range(len(words) - n + 1)}


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate LIALO AI Studio customization tree.")
    parser.add_argument("--require-report", action="store_true", help="Require AI_STUDIO_SETUP_REPORT.md to exist.")
    parser.add_argument("--json", action="store_true", help="Emit machine-readable JSON summary.")
    args = parser.parse_args()

    errors: list[str] = []
    warnings: list[str] = []
    stats: dict[str, object] = {}

    always_on_bytes = 0

    # 1. Root instructions: AGENTS.md and GEMINI.md
    for root_name in ("AGENTS.md", "GEMINI.md"):
        p = ROOT / root_name
        if not p.is_file():
            errors.append(f"Missing root instruction file: {root_name}")
            continue
        raw = p.read_bytes()
        always_on_bytes += len(raw)
        if len(raw) > MAX_RULE_BYTES:
            errors.append(f"{root_name} exceeds {MAX_RULE_BYTES} bytes ({len(raw)} B)")
        txt = raw.decode("utf-8")
        if txt.lstrip().startswith("---\n"):
            errors.append(f"{root_name} must be plain Markdown without leading YAML frontmatter")
        errors.extend(check_links(p, txt))

    # 2. Hooks JSON
    hooks_path = ROOT / ".agents" / "hooks.json"
    if hooks_path.is_file():
        try:
            json.loads(hooks_path.read_text(encoding="utf-8"))
        except Exception as exc:
            errors.append(f"Invalid .agents/hooks.json: {exc}")
    else:
        warnings.append("Missing .agents/hooks.json")

    # 3. Rules under .agents/rules/
    rules_dir = ROOT / ".agents" / "rules"
    rule_files: list[Path] = []
    if not rules_dir.is_dir():
        errors.append("Missing .agents/rules directory")
    else:
        for item in sorted(rules_dir.iterdir()):
            if item.is_dir():
                errors.append(f"Nested directory inside .agents/rules/ is ignored by flat scan: {item.name}")
                continue
            if item.suffix.lower() != ".md":
                warnings.append(f"Non-markdown file in .agents/rules/: {item.name}")
                continue
            rule_files.append(item)
            raw = item.read_bytes()
            if len(raw) > MAX_RULE_BYTES:
                errors.append(f"Rule {item.name} exceeds {MAX_RULE_BYTES} bytes ({len(raw)} B)")
            txt = raw.decode("utf-8")
            meta, _body, fm_errs = parse_frontmatter(txt)
            errors.extend(f"Rule {item.name}: {e}" for e in fm_errs)
            if meta is None:
                errors.append(f"Rule {item.name} missing required YAML frontmatter")
                continue
            trig = meta.get("trigger", "")
            if trig not in VALID_RULE_TRIGGERS:
                errors.append(f"Rule {item.name} has invalid trigger {trig!r}")
            if not meta.get("description", "").strip():
                errors.append(f"Rule {item.name} missing non-empty description")
            if trig == "glob" and not (meta.get("globs") or meta.get("glob")):
                errors.append(f"Rule {item.name} has trigger 'glob' but no globs/glob field")
            if trig == "always_on":
                always_on_bytes += len(raw)
            errors.extend(check_links(item, txt))

    est_always_tokens = always_on_bytes // 4
    if est_always_tokens > MAX_ALWAYS_ON_TOKENS_EST:
        errors.append(f"Estimated always_on tokens ({est_always_tokens}) exceed {MAX_ALWAYS_ON_TOKENS_EST}")

    # 4. Skills under .agents/skills/
    skills_dir = ROOT / ".agents" / "skills"
    skill_names: dict[str, Path] = {}
    skill_shingles: dict[str, set[tuple[str, ...]]] = {}
    skill_count = 0
    ref_count = 0
    if not skills_dir.is_dir():
        errors.append("Missing .agents/skills directory")
    else:
        for sdir in sorted(skills_dir.iterdir()):
            if not sdir.is_dir():
                warnings.append(f"Stray file in .agents/skills/: {sdir.name}")
                continue
            skill_md = sdir / "SKILL.md"
            if not skill_md.is_file():
                errors.append(f"Skill directory missing SKILL.md: {sdir.name}")
                continue
            skill_count += 1
            txt = skill_md.read_text(encoding="utf-8")
            lines = txt.splitlines()
            if len(lines) > MAX_SKILL_LINES:
                errors.append(f"Skill {sdir.name}/SKILL.md exceeds {MAX_SKILL_LINES} lines ({len(lines)})")
            meta, body, fm_errs = parse_frontmatter(txt)
            errors.extend(f"Skill {sdir.name}: {e}" for e in fm_errs)
            if meta is None:
                errors.append(f"Skill {sdir.name}/SKILL.md missing YAML frontmatter")
                continue
            sname = meta.get("name", "")
            sdesc = meta.get("description", "")
            if not sname or not SKILL_NAME_RE.match(sname):
                errors.append(f"Skill {sdir.name} invalid name {sname!r}")
            if sname != sdir.name:
                errors.append(f"Skill folder {sdir.name!r} does not match frontmatter name {sname!r}")
            if sname in skill_names:
                errors.append(f"Duplicate skill name {sname!r} across {skill_names[sname]} and {sdir}")
            skill_names[sname] = sdir
            if len(sdesc.strip()) < 20:
                errors.append(f"Skill {sdir.name} description too short or empty")
            body_bytes = len(body.encode("utf-8"))
            if body_bytes > MAX_SKILL_BODY_BYTES:
                errors.append(f"Skill {sdir.name} body exceeds {MAX_SKILL_BODY_BYTES} bytes ({body_bytes} B)")
            for req_sec in ("## When to Use", "## When NOT to Use", "## Workflow", "## Verification"):
                if req_sec not in body:
                    errors.append(f"Skill {sdir.name} missing required section '{req_sec}...'")
            errors.extend(check_links(skill_md, txt))
            skill_shingles[sdir.name] = shingle_words(body, 6)

            refs = sdir / "references"
            if refs.is_dir():
                for rf in sorted(refs.rglob("*.md")):
                    ref_count += 1
                    rtxt = rf.read_text(encoding="utf-8")
                    errors.extend(check_links(rf, rtxt))

    # Cross-skill duplication check (Jaccard on 6-word shingles)
    skeys = sorted(skill_shingles.keys())
    high_overlap_pairs: list[str] = []
    for i in range(len(skeys)):
        for j in range(i + 1, len(skeys)):
            a, b = skill_shingles[skeys[i]], skill_shingles[skeys[j]]
            if not a or not b:
                continue
            jacc = len(a & b) / float(len(a | b))
            if jacc > 0.25:
                high_overlap_pairs.append(f"{skeys[i]} <-> {skeys[j]} ({jacc:.2f})")
    if high_overlap_pairs:
        warnings.append("High skill phrase overlap: " + ", ".join(high_overlap_pairs))

    # 5. Studio documentation in docs/ai-studio/
    studio_dir = ROOT / "docs" / "ai-studio"
    expected_docs = list(REQUIRED_STUDIO_DOCS)
    if args.require_report:
        expected_docs.append("AI_STUDIO_SETUP_REPORT.md")
    doc_files: list[Path] = []
    if not studio_dir.is_dir():
        errors.append("Missing docs/ai-studio directory")
    else:
        for req in expected_docs:
            if not (studio_dir / req).is_file():
                errors.append(f"Missing studio document: docs/ai-studio/{req}")
        for md in sorted(studio_dir.glob("*.md")):
            doc_files.append(md)
            txt = md.read_text(encoding="utf-8")
            if len(txt.strip()) < 100:
                errors.append(f"Studio doc unexpectedly empty: docs/ai-studio/{md.name}")
            errors.extend(check_links(md, txt))

    stats = {
        "rules_count": len(rule_files),
        "skills_count": skill_count,
        "skill_references_count": ref_count,
        "studio_docs_count": len(doc_files),
        "always_on_bytes": always_on_bytes,
        "always_on_tokens_est": est_always_tokens,
        "errors": errors,
        "warnings": warnings,
    }

    if args.json:
        print(json.dumps(stats, indent=2))
    else:
        print("=== LIALO AI STUDIO VALIDATION ===")
        print(
            f"Rules: {len(rule_files)} | Skills: {skill_count} (+{ref_count} refs) | "
            f"Studio Docs: {len(doc_files)} | Always-On Est: ~{est_always_tokens} tokens ({always_on_bytes} B)"
        )
        for w in warnings:
            print(f"  WARN: {w}")
        for e in errors:
            print(f"  ERROR: {e}")
        print(f"RESULT: {len(errors)} error(s), {len(warnings)} warning(s)")

    return 0 if not errors else 1


if __name__ == "__main__":
    sys.exit(main())
