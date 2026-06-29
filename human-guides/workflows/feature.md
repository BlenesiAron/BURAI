# Workflow: New Feature

> Two paths: **Manual** (multi-session, you control each step) or **Orchestrated** (single session, the orchestrator agent drives).
> Choose based on preference and complexity.

---

## Path A: Orchestrated (Single Session)

> The orchestrator agent conducts the full lifecycle in one session — Q&A, planning, implementation, review, fixes.
> Best for: well-scoped features where you want maximum speed with minimal session management.

### Start the Session
```
Read @.burai/agents/orchestrator.md and follow it.
I want to build [feature description].
```

The orchestrator will:
1. Check git state, create a feature branch
2. Ask you to build context (respond OKE until you're done)
3. Ask its own clarifying questions
4. Write CONTEXT.md with all decisions
5. Invoke the planner agent for PLAN.md (with Scope + Depends on per phase)
6. Ask for your plan approval
7. Calculate execution waves and implement phase by phase
8. Run a review, then /review-walkthrough with you
9. Handle fixes based on your decisions
10. Wrap up for manual testing and commit

### Key Commands During Orchestrated Sessions
- **CONTINUE** — resume from where the orchestrator left off (reads Orchestrator State from PLAN.md)
- Approve/reject plan when asked
- Choose fix strategy on phase failures (debug, skip, stop)

### Task Folder Created
```
docs/tasks/[yyyymmdd-short-description]/
  ├─ CONTEXT.md     ← business + technical decisions from Q&A
  ├─ PLAN.md        ← phased plan + progress + orchestrator state
  ├─ REVIEW.md      ← reviewer output
  └─ LOCK.yaml      ← runtime file scopes during parallel execution (transient)
```

### Session Recovery
If the session dies, start a new session:
```
Read @.burai/agents/orchestrator.md and follow it.
Continue the feature from docs/tasks/[yyyymmdd-short-description]/
Read CONTEXT.md and PLAN.md to rebuild context.
```

---

## Path B: Manual (Multi-Session)

> You control each session individually. Best for: learning the codebase, complex features that need human judgment at every step, or when you want tighter control.
> This is how Anthropic built Cowork: small, testable, incremental sessions.

### Session 1: Explore & Plan (15 min)

Create a task folder and plan the work:

```
MODE: plan
SCOPE: [all relevant directories]
CONTEXT: I want to add [feature description].
  Read docs/context/ files first if they exist (ARCHITECTURE.md, PATTERNS.md,
  DATA_MODEL.md, API_SURFACE.md, DEPENDENCIES.md) to understand existing
  architecture before planning.
CONSTRAINT: Do NOT implement. Only create a plan document.
DONE WHEN: Task folder created at docs/tasks/[yyyymmdd-short-description]/ with
  PLAN.md containing a phased breakdown.

Use @.burai/agents/planner.md
```

The task folder is where all artifacts for this feature live — plan, notes,
test plans, API designs, anything relevant. Keep related files together so
context can be rebuilt across sessions.

Review the plan. Adjust phases. Each phase should be ONE session.

### Session 2: Review Plan

Before implementing, have the agent critically review its own plan:

```
MODE: plan
SCOPE: docs/tasks/[yyyymmdd-short-description]/PLAN.md + all source files referenced in the plan
CONTEXT: Review this plan against the actual codebase before we start
  implementing. Read docs/context/ files for architecture and pattern rules.
CONSTRAINT: Do NOT implement anything. Only analyze and update the plan.
DONE WHEN: Plan reviewed and updated with findings. Specifically check:

  1. Inconsistencies — does anything contradict existing behavior or docs?
  2. Underspecified behavior — edge cases, error scenarios, state transitions
     not addressed?
  3. Architecture conflicts — does the approach violate patterns in
     docs/context/PATTERNS.md or ARCHITECTURE.md?
  4. Code reuse — are there existing utilities or services we should reuse
     instead of building from scratch?
  5. Missing acceptance criteria — what does "done" look like that isn't
     captured yet?

  Ask me clarifying questions for anything ambiguous.
  Update the plan with your findings.

Use @.burai/agents/planner.md
```

This catches design issues before any code is written — when changes are free.

### Session 3-N: Implement Each Phase (20-30 min each)
```
MODE: implement
SCOPE: [files listed in this phase of the plan]
CONTEXT: Implementing Phase [N] of docs/tasks/[yyyymmdd-short-description]/PLAN.md
CONSTRAINT: Only change files listed in this phase. Write tests first.
DONE WHEN: All tests pass, including existing ones.

Use @.burai/agents/implementer.md
```

### Session N+1: Integration Review
```
MODE: review
SCOPE: All files changed across all phases
CONTEXT: Reviewing the complete [feature name] implementation
CONSTRAINT: Do NOT fix anything. Only report issues.
DONE WHEN: Review document with findings.

Use @.burai/agents/reviewer.md
```

### Session N+2: Fix Review Findings
```
MODE: implement
SCOPE: Files with CRITICAL/WARNING findings from review
CONTEXT: Fixing issues found in review
CONSTRAINT: Only fix reported issues. Do not refactor.
DONE WHEN: All issues addressed, tests pass.
```

---

## Which Path to Choose?

| Factor | Orchestrated (Path A) | Manual (Path B) |
|--------|----------------------|-----------------|
| Speed | Faster — one session, automated transitions | Slower — you manage each session |
| Control | Orchestrator drives, you approve at gates | You drive every step |
| Context risk | Orchestrator manages compaction + subagents | Fresh context per session |
| Best for | Well-scoped features, routine work | Complex features, learning new code |
| Session recovery | CONTINUE command + PLAN.md state | Each session is self-contained |

## Key Principles (Both Paths)
- **Never combine planning and implementation in the same step.**
- **Each phase should be independently testable.**
- **If something goes wrong, the task folder has everything needed to recover.**
