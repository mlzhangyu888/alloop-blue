---
name: OpenSpec: Business Manager First
description: For new or updated business managers, draft the OpenSpec change and tasks before coding.
category: OpenSpec
tags: [openspec, business-manager, planning]
---
<!-- OPENSPEC:START -->
**Guardrails**
- Do not write SDK code until the OpenSpec change (proposal + tasks + deltas) is drafted and approved.
- Keep scope focused on the business manager’s responsibilities, protocol coverage, and data streams.
- Follow `openspec/AGENTS.md` for formatting; every requirement needs at least one `#### Scenario:`.
- Use project quick references first: `docs/QUICK_REFERENCE.md` and `docs/CODE_MAP.md` to ground the proposal.

**Steps**
1. Clarify the manager scope: name, responsibilities, target commands/responses, streams to expose, and expected error handling.
2. Check for overlaps: run `openspec list` / `openspec list --specs` and skim existing managers in `lib/src/core/managers/business/` to avoid duplication.
3. Pick a unique verb-led change ID (e.g., `add-sleep-manager`) and scaffold `proposal.md`, `tasks.md`, and spec delta files under `openspec/changes/<id>/`.
4. Write spec deltas describing the manager behaviour (APIs, command/response mapping, stream semantics) under `## ADDED|MODIFIED Requirements`, with concrete scenarios for success and failure.
5. Flesh out `tasks.md` as an ordered checklist: protocol additions, manager API surface, AlloopDevice integration, tests (unit/integration), and doc updates.
6. Validate with `openspec validate <id> --strict`; resolve all issues before moving to implementation.

**Reference**
- Use `@.codex/templates/new-business-manager.md` during implementation once the change is approved.
- Map protocol details to the Alloop Bluetooth docs and existing manager patterns (e.g., BaseBusinessManager + StreamManager).
<!-- OPENSPEC:END -->
