# Issue Types — Reference

Jira project key: **BURA**

---

## Hierarchy

```
Story
└── Sub-task (Frontend)
└── Sub-task (Backend)
└── Sub-task (Migration)

Task       (standalone — no parent)
Bug        (standalone — no parent)
Hotfix     (standalone — no parent; branches from master)
```

Stories are the only parent type. Tasks, Bugs, and Hotfixes are always standalone. Sub-tasks always belong to a Story.

---

## When to Use Each Type

| Use | When |
|-----|------|
| **Story** | A user-facing capability that can be broken into Frontend / Backend / Migration sub-tasks. Business value is clear; implementation details are not the Story's concern. |
| **Task** | A bounded technical unit with no natural parent Story — infrastructure changes, refactors, tooling updates, standalone features that don't require a Story wrapper. |
| **Bug** | A deviation from documented or expected behavior in a non-production branch. Requires concrete reproduction steps. |
| **Hotfix** | Same as Bug, but the fix targets production and branches from `master`, not `dev`. Use sparingly — only for critical production issues. |
| **Sub-task** | Implementation work that belongs under a Story. Always one of: Frontend, Backend, or Migration. Never nest sub-tasks under Tasks, Bugs, or Hotfixes. |

---

## Story

**Project-aware:** No. Stories are project-agnostic.

**Scope:** End-user and tester perspective only. No technical implementation details (no component names, API routes, Redux slices, or BE specifics).

**Sub-tasks:** Never auto-generate. The team decides if and when to break a Story into sub-tasks.

**AI Context:** Always omitted. Never offer.

**Required fields:**
- Summary — user-facing, outcome-oriented
- Acceptance Criteria — written from a tester's perspective; each item independently verifiable
- Description — business context, user need, or background only
- Wireframe — empty heading always present (design is attached separately by the team)

**Entry flow:** Stories use the Story Planning Phase (four phases: Context Dump → Challenge Round → Alignment Gate → Generate). See SKILL.md for the full process.

**Challenge checklist** — push back on any of these during Phase B:
- Scope covering multiple independent capabilities (split suggestion required)
- AC items not independently testable
- Missing error states or empty states
- Technical implementation details in the Story body (belongs in a Sub-task)
- Vague scope ("improve performance", "enhance usability")
- Missing user persona or unclear beneficiary
- Stories that solve a technical problem rather than a user problem
- AC items that restate the summary without adding specificity
- Wireframe or design availability not considered
- Multi-Site impact not addressed

**Template:**
```
**[Summary]**

---

## Acceptance Criteria
1. [item]

## Description
[content]

## Wireframe
```

---

## Task

**Project-aware:** Yes. Read ARCHITECTURE.md, CONFIG.md, PATTERNS.md before writing. (DOMAIN.md is always read on invocation.)

**Parent:** None (standalone).

**Implementation levels:** Frontend / Backend / Migration

**AI Context:** Offer after output.

**Required fields:**
- Summary
- Acceptance Criteria — implementation outcome; what "done" looks like
- Description — implementation scope, affected modules, dependencies
- Wireframe — empty heading always present

**Q&A focus:**
- What is the precise scope? What is explicitly out of scope?
- Which modules or services are affected?
- Are there dependencies on other tickets or backend changes?
- What does "done" look like — how will the implementer know it's complete?

**Template:**
```
**[Summary]**

---

## Acceptance Criteria
1. [item]

## Description
[content]

## Wireframe
```

---

## Bug

**Project-aware:** Yes. Read ARCHITECTURE.md, CONFIG.md, PATTERNS.md before writing. (DOMAIN.md is always read on invocation.)

**Parent:** None (standalone).

**Implementation levels:** Frontend / Backend / Migration

**AI Context:** Offer after output.

**Required fields:**
- Summary — describe the broken behavior, not the fix
- Reproduction Steps — numbered, deterministic; must reach the bug reliably
- Acceptance Criteria — the corrected behavior; what passing looks like
- Description — additional context (affected sites, frequency, workaround if any)

**Q&A focus:**
- What are the exact steps to reproduce?
- What is the expected behavior?
- What is the actual behavior?
- Which environment, site, or user role does it affect?
- Is there a known workaround?

**Template:**
```
**[Summary]**

---

## Reproduction Steps
1. [step]

## Acceptance Criteria
1. [item]

## Description
[content]
```

---

## Hotfix

**Behavior:** Identical to Bug in all respects.

**Distinction:** Targets production. The fix branch is cut from `master`, not `dev`. Merged back to both `master` and `dev`.

**Reminder:** Print the following line ABOVE the spec block (outside the copyable area):
```
⚠ Hotfix — branches from master, not dev.
```

Do not include this reminder inside the spec body itself.

**Template:** Same as Bug.

---

## Sub-task

**Project-aware:** Yes. Read ARCHITECTURE.md, CONFIG.md, PATTERNS.md before writing. (DOMAIN.md is always read on invocation.)

**Parent:** Always a Story (required). Capture the parent's issue key or title.

**AI Context:** Offer after output.

**Types:** Frontend / Backend / Migration

Sub-tasks exist because most Stories require coordinated work across three distinct concerns — the UI, the API/service layer, and the config layer. Splitting these into separate sub-tasks gives each concern its own AC, assignee, and definition of done.

**Template:**
```
**[Summary]**

---

## Acceptance Criteria
1. [item]

## Description
[content]
```

### Sub-task: Frontend

**Scope:** BURA-FE React SPA changes.

**Description guidance:** Name the affected Redux slice, API endpoint, component, or hook. Reference the vertical slice layer (types → api → actions → store → selectors → pages). Mention if config-driven schema changes drive the UI behavior.

**AC guidance:** Each item should reflect a user-observable or developer-verifiable outcome (e.g., "The grid renders X column", "Submitting the form calls POST /sites/${siteId}/...").

**SCOPE for AI Context:**
```
src/pages/common/<domain>/
src/api/<domain>Api.ts
src/store/<domain>-slice/
src/selectors/<domain>Selectors.ts
```

### Sub-task: Backend

**Scope:** BE API / service layer changes.

**Description guidance:** Describe the API contract — endpoint path, HTTP method, request/response shape, business rules. Keep FE-specific references out. The skill has no access to the BE codebase; keep descriptions at the interface level.

**AC guidance:** Focus on API contract correctness (status codes, response shape, validation behavior, authorization).

**SCOPE for AI Context:**
```
Backend API — <domain> endpoints
```

### Sub-task: Migration

**Scope:** MongoDB config changes in BURA's config-driven architecture.

**Rationale:** BURA's behavior is largely controlled by MongoDB documents, not frontend code. Feature toggles, dynamic schemas, form field definitions, route visibility, and site-specific overrides all live in the config layer. Nearly every Story that introduces a new feature or modifies existing behavior requires a Migration sub-task to capture these config changes independently — so they can be reviewed, tested, and deployed separately from code changes.

**Description guidance:** List the specific config keys, MongoDB collections, and per-site scope. Reference `docs/context/CONFIG.md` for config structure. Common targets:
- `configs` collection — site-level feature flags, `dynamicSchemas`, `pages`, `siteInfo`
- `commonValues` collection — shared lookups, enum values
- `contentTypes` collection — content type definitions
- `scheduledJobs` collection — scheduled job config

State which sites are affected (all sites, a specific site type — POWA/POFA/LYO/MIPO/CMMS — or a named site).

**AC guidance:** List each config key or document that must exist or change, and the expected value or shape.

**SCOPE for AI Context:**
```
docs/context/CONFIG.md
docs/dump/<relevant-collection>/
```

---

## Markdown Formatting Reference

Output format for all ticket types. Paste directly into Jira Cloud's new editor — formatting renders on paste.

| Element | Syntax | Example |
|---------|--------|---------|
| Bold | `**text**` | `**must not exceed 100 items**` |
| Italic | `*text*` | `*IN_PROGRESS*` |
| Inline code | `` `text` `` | `` `fetchContainersAction` `` |
| Heading | `## Title` | `## Acceptance Criteria` |
| Numbered list item | `1. item` | `1. The grid renders the column` |
| Horizontal rule | `---` | separator after summary |

**Inline formatting rules:**
- `**bold**` — important requirements or constraints; anything the reader must not miss in a dense AC item
- `*italic*` — status values (*IN_PROGRESS*, *DEPOSIT*), UI element titles (*Container Finder*, *Job Management Tab*), light emphasis within prose
- `` `backtick` `` — any technical identifier or expression that can appear verbatim in code or config: property names, field names, API endpoint paths, config keys, collection names, MongoDB field paths, Redux slice names, component names, hook names, function names
  - Examples: `fetchContainersAction`, `/sites/${siteId}/containers`, `isQueryable`, `dynamicSchemas.jobs`, `ContainerStatusesEnum`, `useDynamicForm`
- Apply sparingly — highlight what is easy to miss in a dense sentence; a sentence with four formatted terms is noise, not clarity

**Domain term capitalization** — always capitalize these terms regardless of position in a sentence:
Site / Sites, Job / Jobs, Container / Containers, Partner / Partners

Correct: "The user can filter Containers by status", "Applies to all Sites of type POWA", "The Job is created in TODO status"

---

## AC Writing Guidelines

- Devs use AC as their primary implementation reference — make it complete
- Nothing important should appear only in Description; if it's a requirement, put it in AC
- Each item is independently testable and specific (avoid "works correctly")
- For Stories: write from the tester's perspective ("User can...", "System displays...")
- For Tasks / Sub-tasks: write from the implementation outcome perspective ("The endpoint returns...", "The `containersSlice` stores...")
- Do not restate the summary — AC adds specificity, not repetition
- Cover error states, edge cases, and empty states when they matter
- Use backticks for code identifiers within AC items: endpoint paths, slice names, config keys, enum values, function names

## Description Writing Guidelines

- Implementation detail only — not a restatement of AC
- Two to five sentences is typical; use a list for discrete steps
- Frontend: name the affected slice, endpoint, or component
- Backend: describe the API contract
- Migration: list the config keys, collections, and per-site scope
- Avoid padding — every sentence should add information not already in AC
