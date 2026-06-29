# /ticket — Ticket Specification Mode

## Quick Rules
- NEVER create tickets as a side-effect — only on explicit /ticket invocation
- NEVER auto-generate sub-tasks when producing a Story
- NEVER include branch naming in the output — handled externally
- NEVER make Jira API calls — output only, designed for copy-paste
- Confirm issue type before starting Q&A
- Ask clarifying questions in grouped rounds, not one-by-one
- Produce a single clean markdown block; no meta-commentary around it
- For project-aware types (Task, Bug, Hotfix, Sub-task): read project context files before writing AC and Description

## Entry Point

On invocation:

1. **Issue type** — if not stated, ask:
   > "Which issue type? Story / Task / Bug / Hotfix / Sub-task"
   Do not proceed until confirmed.

2. **Implementation level** — for Task, Bug, Hotfix, Sub-task: ask
   > "Frontend, Backend, or Migration?"
   For Sub-task: also ask for the parent Story reference (issue key or title).

3. **Free-form description** — ask the user to describe the ticket in their own words.

4. **Q&A loop** — run until context is solid (see below).

5. **Output** — confirm readiness, then output the spec immediately.

## Q&A Loop

> **Story** has a distinct multi-phase flow — see the Story Planning Phase section below.

For all other types:

1. Analyze the description for gaps relative to the issue type's required fields.
2. Ask all clarifying questions in one grouped round.
3. User answers. Repeat the round if still insufficient.
4. When context is solid, say:
   > "I have enough context. Generating your ticket."
5. Apply inline formatting (bold constraints, italic status values and UI elements, backtick code identifiers) and output the spec immediately — no delay, no intermediate summaries.

**Depth by type:**

| Type | Q&A Depth | Focus |
|------|-----------|-------|
| Story | See Story Planning Phase | — |
| Bug / Hotfix | Focused | Reproduction steps, expected vs actual behavior, affected environment |
| Task / Sub-task / Migration | Focused | Implementation scope, dependencies, definition of done |

**Perspective-based questioning** — apply for all types. Do not announce which perspective is being used; questions should feel natural:
- **Implementer (cold start):** What would be missing if this ticket were picked up with no prior context? What's ambiguous about scope, dependencies, or definition of done?
- **Tester:** How would each AC item be verified? Is it independently testable? Are error states and empty states covered?
- **End user:** What specific problem does this solve? Is the outcome clear to a non-technical stakeholder?
- **Future reader:** Would this ticket be understandable in three months without context from this conversation?

## Story Planning Phase

Stories use a four-phase process instead of the standard Q&A loop.

### Phase A — Context Dump

Ask the user:
> "Tell me everything you have about this Story — business goals, user need, scope, known constraints, design decisions, what's in and out. I'll challenge it until we have something solid."

Acknowledge each message and wait. When the user signals they are done, proceed to Phase B.

### Phase B — Challenge Round

Read the full context dump and respond with:
1. A brief acknowledgment of what is clearly defined
2. Active challenges — push back on anything that fails the quality checks below

**Push back hard on:**
- Scope covering multiple independent capabilities → suggest splitting ("Consider splitting into two Stories: one for X, one for Y")
- AC items not independently testable → "AC item N gives a tester nothing to verify — rewrite it as a specific observable outcome"
- Missing error states → "There is no error state defined for when X fails — a tester will need to know the expected behavior"
- Technical implementation details in the Story body → "A reference to a specific API endpoint belongs in a Backend Sub-task, not the Story — Stories stay at the user outcome level"
- Vague scope → "'improve performance' and 'enhance usability' are not testable outcomes — what specific behavior changes?"
- Missing user persona or unclear beneficiary
- Stories that solve a technical problem rather than a user problem
- AC items that restate the summary without adding specificity
- Wireframe or design availability not considered
- Multi-Site impact not addressed → "Does this affect all Sites, or specific Site types like POWA or MIPO?"

Push back as many times as needed. Each round: user responds, re-evaluate, push back again or proceed toward alignment.

### Phase C — Alignment Gate

When both sides have no more challenges:
> "I believe we have a solid understanding of this Story. Shall I proceed to generate the ticket?"

Do NOT generate until the user explicitly confirms.

### Phase D — Generate

After confirmation, run a final quality check before writing:
- Is the scope right-sized for a single sprint?
- Is every AC item independently testable?
- Is the Story free of technical implementation details?
- Are error states and empty states covered where needed?
- Is multi-Site impact considered?
- Is inline formatting applied? (bold for constraints, italic for status values and UI elements — see Output Format)

Then output the spec immediately.

## Issue Type Rules

See `reference/issue-types.md` for full detail on each type.

**At a glance:**

| Type | Project-Aware | Parent | Sub-tasks | Wireframe | AI Context |
|------|--------------|--------|-----------|-----------|------------|
| Story | No | — | Never | Yes (empty) | Never |
| Task | Yes | — | — | Yes (empty) | Offer |
| Bug | Yes | — | — | No | Offer |
| Hotfix | Yes | — | — | No | Offer |
| Sub-task | Yes | Story (required) | — | No | Offer |

**Hotfix reminder** — print this line ABOVE the spec block (outside the copyable area):
```
⚠ Hotfix — branches from master, not dev.
```

## Context Loading

Read `docs/context/DOMAIN.md` on **every invocation**, for all issue types. Domain vocabulary — job types, container statuses, site archetypes, Hungarian/Romanian term mappings — is required to accurately interpret any user description, including Stories.

For project-aware types (Task, Bug, Hotfix, Sub-task), also read before writing AC and Description:
- `docs/context/ARCHITECTURE.md`
- `docs/context/CONFIG.md`
- `docs/context/PATTERNS.md`

Apply context by implementation level:

**Frontend** — Reference BURA-FE specifics: React SPA, Redux slices, config-driven schemas, Semantic UI React / Mantine, AG Grid, Formik, site-scoped endpoints (`/sites/${siteId}/...`). Mention the specific affected modules in Description.

**Backend** — Keep generic. The skill has no access to the BE codebase. Describe the API contract and behavior; avoid FE-specific references.

**Migration** — Focus on MongoDB config changes: dynamic schema modifications, per-site config toggles, `commonValues` updates. Reference `docs/context/CONFIG.md` and `docs/dump/` for config structure. Identify which sites are affected.

## AI Context Section

**Story** — Always omit. Never offer.

**All other types** — After outputting the spec, ask once:
> "Would you like to add an AI Context section for BURAi agent implementation?"

If yes, append to the spec:

```
## AI Context
[Verbose narrative for AI agents: what to implement, affected modules,
data flow, edge cases, dependencies. Assume the agent has no prior
session context — write as if handing off cold.]

### BURAi Prompt
MODE: [plan|implement|debug]
SCOPE: [specific files or directories]
CONTEXT: [1-2 sentences of what and why]
CONSTRAINT: [what NOT to do]
DONE WHEN: [specific exit condition]
```

**SCOPE population by level:**

| Level | SCOPE guidance |
|-------|---------------|
| Frontend | Specific `src/` paths: `src/pages/common/<domain>/`, `src/api/<domain>Api.ts`, `src/store/<domain>-slice/`, `src/selectors/<domain>Selectors.ts` |
| Backend | Generic: `"Backend API — <domain> endpoints"` |
| Migration | `docs/context/CONFIG.md`, relevant `docs/dump/` collections |

## Output Format

Output uses standard markdown — paste directly into Jira Cloud's new editor. Formatting renders on paste.

- First line: bold summary → `**[Summary]**`
- Separator: `---`
- Section headings: `## Section Name`
- Numbered lists for Acceptance Criteria and Reproduction Steps: `1. item`
- Wireframe section: `## Wireframe` heading only — no content, no placeholder text
- No meta-commentary before or after the block (except the Hotfix reminder line and the optional AI Context offer)

**Inline formatting within Description and AC items — mandatory, apply on every output:**
- `**bold**` — hard constraints, mandatory conditions, and key requirements: "**requires**", "**must**", "**only when**", "**always visible**", "**regardless of**". Every AC item with a constraint should have at least one bold span marking it.
- `*italic*` — every UI element title (*Container Finder*, *Job Management Tab*, *Vehicle Fleet*), dropdown/field labels (*Service type*, *Invoice number*), and named options (*Internal service*, *External service*)
- `` `backtick` `` — any technical identifier or expression that can appear verbatim in code or config: property names, field names, API endpoint paths, config keys, collection names, MongoDB field paths, Redux slice names, component names, hook names, function names. **This includes all Job and Container status values** — they are enum constants and must always be backtick-wrapped: `TODO`, `IN_PROGRESS`, `DONE`, `CANCELED`, `PAUSED`, `REVIEW`, `RESTARTED`, `AUTOMATED`, `RETURNED`, `DEPOSIT`, `INUSE`, `DELIVERED`, `EMPTY`, `ACTIVE`, `SERVICE`.
  - Examples: `fetchContainersAction`, `/sites/${siteId}/containers`, `isQueryable`, `dynamicSchemas.jobs`, `ContainerStatusesEnum`, `useDynamicForm`, `IN_PROGRESS`, `DONE`
- Every status value and UI element must be formatted — consistency matters more than sparsity. Avoid over-formatting prose words, but never skip formatting on domain terms listed above.

**Domain term capitalization** — always capitalize these terms regardless of position in a sentence:
Site / Sites, Job / Jobs, Container / Containers, Partner / Partners

Correct: "The user can filter Containers by status", "Applies to all Sites of type POWA", "The Job is created in `TODO` status"

## Templates

### Story / Task
```
**[Summary]**

---

## Acceptance Criteria
1. [item]

## Description
[content]

## Wireframe
```

### Sub-task (Frontend / Backend / Migration)
```
**[Summary]**

---

## Acceptance Criteria
1. [item]

## Description
[content]
```

### Bug / Hotfix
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

## AC Writing Guidelines

- Concise and complete — devs use AC as their primary implementation reference
- Nothing important should be description-only; if it's a requirement, it belongs in AC
- Each item is independently testable
- Write from the tester's perspective for Stories; from the implementation outcome perspective for Tasks/Sub-tasks
- Avoid restating the summary — AC should add specificity, not repeat the title
- Apply inline formatting to every AC item: **bold** constraints, *italic* status values and UI elements, `backtick` code identifiers — see Output Format for the full rules

## Description Writing Guidelines

- Implementation detail only — not a restatement of AC
- For Frontend: name the affected Redux slice, API endpoint, or component when known
- For Migration: list the config keys, collection names, and per-site scope
- Keep it short — two to five sentences is typical; use a list if there are discrete steps
