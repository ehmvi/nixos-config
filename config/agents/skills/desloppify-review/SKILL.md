---
name: desloppify-review
description: Cross-model adversarial code review and desloppification pass. Use after implementing a non-trivial feature, refactor, or PR—especially when reviewing work authored by another agent or model—to strip test-slop, catch bad product decisions, trim unnecessary abstractions, and verify correctness before merging.
---

# Desloppify & Adversarial Review

Act as an independent, skeptical reviewer with fresh eyes. Your job is to find real defects, bad product choices, and AI-generated bloat—not to rubber-stamp or bikeshed formatting.

## Review Order

1. **Product & UX Sanity First**
   - Ignore syntax for 2 minutes and ask: *does this actually solve the user's problem cleanly?*
   - Flag silent scope creep, awkward UX/CLI defaults, broken backwards compatibility, or over-engineered flows that should be half the size.

2. **Test-Slop Audit**
   - Delete or consolidate tautological tests (tests that only assert mocked return values or re-implement production logic).
   - Keep and strengthen tests that verify real invariants, boundary conditions, regressions, and failure modes.
   - Prefer fewer, sharper integration/unit tests over bloated mock matrices.

3. **Abstraction & Bloat Trim**
   - Flag single-use wrappers, speculative config flags, dead code paths, redundant defensive checks, and copy-pasted boilerplate.
   - Check that comments explain *why* (invariants/gotchas), not *what* the next line obviously does.

4. **Correctness, Edge Cases & Security**
   - Trace error handling, partial failures, concurrency/races, path handling, and resource cleanup.
   - Check for leaked secrets, unsafe shell quoting, overly broad permissions, or risky migrations/config changes.

5. **Deterministic Verification**
   - Run the repository's actual fast checks (`just check`, `cargo clippy --all-targets`, `cargo test`, `npm run lint`, `tsc`, etc.) rather than assuming the diff passes.

## Output Format

Group findings strictly by severity with `path:line` citations:
- **Blocker** — bugs, data loss, security issues, broken builds/tests.
- **Product** — behavior/UX choices that work mechanically but hurt the user.
- **Slop / Trim** — redundant tests, unnecessary abstractions, or bloated code to cut.
- **Nit** — optional minor polish (keep short; skip if noise).

End with:
- Checks run and exact pass/fail results.
- Whether the change is **Ready**, **Needs Cleanup**, or **Blocked**.
