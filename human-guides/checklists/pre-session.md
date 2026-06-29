# Pre-Session Checklist

Before starting ANY AI coding session, answer these 5 questions:

## 1. What is the ONE outcome?
Write it in one sentence. If you need "and" — split into two sessions.
```
Example BAD:  "Migrate Redis pub/sub to streams AND update all handlers"
Example GOOD: "Create the RedisStreamPublisher adapter"
```

## 2. Which mode?
- [ ] **Orchestrate** — full feature lifecycle in one session (Q&A → plan → implement → review)
- [ ] **Plan** — produce a markdown document, no code changes
- [ ] **Implement** — write code with tests, following a plan
- [ ] **Debug** — find and fix a specific bug
- [ ] **Review** — analyze code, report issues, no changes
- [ ] **Explore** — understand code, answer questions, no changes

## 3. What's in scope?
List the directories/files. Everything else is OFF LIMITS.
```
SCOPE: app/services/profile_service.py, app/interfaces/profile/repo.py, tests/test_profile_service.py
```

## 4. What does "done" look like?
```
Example: "Unit test for get_or_create_profile passes"
Example: "Plan document written to docs/tasks/20260304-redis-migration/PLAN.md"
Example: "Root cause identified with evidence, fix not yet applied"
```

## 5. How long should this take?
- Quick task: ~5 minutes, ~10 messages
- Medium task: ~15 minutes, ~20 messages
- Large task (split if possible): ~30 minutes, ~30 messages

If you're estimating > 30 minutes, you MUST split into smaller sessions.

---

## Quick-Start Templates

### Orchestrated Feature Session
```
Read @.burai/agents/orchestrator.md and follow it.
I want to build [feature description].
```
Note: For orchestrated sessions, you do NOT need to answer questions 1, 3, 4, 5 above — the orchestrator handles scoping, planning, and done conditions interactively. Just pick the mode and go.

### Planning Session
```
I need a plan for [X]. Read @.burai/agents/planner.md and follow it.
SCOPE: [directories to analyze]
Create a task folder at docs/tasks/[yyyymmdd-name]/ and write the plan to PLAN.md.
Do NOT implement anything.
```

### Implementation Session
```
Implement Phase [N] from docs/tasks/[yyyymmdd-name]/PLAN.md. Read @.burai/agents/implementer.md and follow it.
Read docs/context/ files if they exist for architecture and pattern context.
SCOPE: [files from the plan]
Write tests first, then implement. Run tests after.
```

### Debug Session
```
Debug this error. Read @.burai/agents/debugger.md and follow it.
Read docs/context/ files if they exist for architecture and dependency context.
SCOPE: [directory]
ERROR: [paste traceback]
Trace the root cause first. Do NOT change code until I confirm.
```
