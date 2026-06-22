# Vibe-Coding Playbook

> Universal principles for AI-assisted development. Works with Claude Code, OpenCode, KiloCode, Codex, Gemini CLI.
> Based on analysis of 556 messages across 78 sessions.

## The 5 Laws of Vibe-Coding

### Law 1: One Session = One Atomic Outcome
Never pack multiple phases into one session. Each session must produce ONE testable, deployable result.

**Bad:** "Migrate the entire profile service across 4 phases"
**Good:** "Phase 1: Create the new interface and adapter. Run tests. Done."

Why: 56% of your sessions ended as "mostly achieved" because scope was too large.

### Law 2: Constrain Before You Prompt
Every prompt must declare: MODE (plan/implement/debug/review), SCOPE (which files/services), and STOP CONDITION (what "done" looks like).

**Bad:** "Fix the Redis streaming issue"
**Good:** "MODE: debug. SCOPE: academy-LangChain/app/infrastructure/transport/. STOP: root cause identified and explained, no code changes yet."

Why: 26 wrong-approach corrections happened because the AI didn't know your intent.

### Law 3: Trace Before You Touch
For debugging, ALWAYS require a full trace before any fix. Never let the AI patch symptoms.

**Template:** "Trace the full call chain from [entry point] to [error]. State your hypothesis. Do NOT change any code until I confirm."

Why: Datetime serialization took 3 rounds, Redis had multiple wrong guesses. One trace upfront would have saved all of it.

### Law 4: Tests Are the Loop Condition
The AI must run tests after every change. If tests don't exist, write them FIRST.

**Prerequisite:** The feedback loop must be established before real work begins — verify that test commands actually run from the CLI during onboarding (see Session 3 in the [onboarding workflow](.vibe/human-guides/workflows/new-project-onboarding.md)). Without a working test command, this law can't be enforced.

**Template:** "Write a failing test for [expected behavior]. Then implement the minimal fix. Run tests. If red, analyze why — don't guess."

Why: This is how Anthropic built Cowork. Test-driven AI loops are the single biggest productivity multiplier.

### Law 5: Parallel by Default
Multi-service or multi-file work should use parallel agents/tasks. Never let the AI work sequentially across independent concerns.

**Template:** "Use parallel agents: Agent 1 handles [service A], Agent 2 handles [service B]. Each agent reads existing code first, then implements, then runs tests independently."

Why: You already use Task (85 calls) but had to redirect Claude to parallel work multiple times.

---

## Session Templates

### Before ANY Session
Ask yourself:
1. What is the ONE outcome I want?
2. Which mode? (plan / implement / debug / review / explore)
3. What files/services are in scope?
4. What does "done" look like?
5. Can I break this into a smaller piece?

### Prompt Structure (Universal)
```
MODE: [plan|implement|debug|review|explore]
SCOPE: [files or directories]
CONTEXT: [1-2 sentences of what and why]
CONSTRAINT: [what NOT to do]
DONE WHEN: [specific exit condition]
```

---

## Anti-Patterns You Must Stop

### 1. The "Fix It" Anti-Pattern
**You say:** "Fix this error" (pastes traceback)
**AI does:** Patches the symptom, breaks something else
**Instead:** "Trace this error from entry to failure. What is the root cause? Show me the call chain. No code changes."

### 2. The "Do Everything" Anti-Pattern
**You say:** "Migrate the Redis pub/sub to streams, update all handlers, and test it"
**AI does:** Gets 60% done, hits rate limit, leaves half-migrated code
**Instead:** Session 1: "Create the stream publisher adapter." Session 2: "Swap the DI wiring to use streams." Session 3: "Update handlers and run integration tests."

### 3. The "Free Text" Anti-Pattern
**You say:** "Let's work on the profile service"
**AI does:** Starts reading random files, guesses what you want
**Instead:** "MODE: implement. SCOPE: app/services/profile_service.py. Add a `get_or_create_profile` method that calls the shared-data-service. DONE WHEN: unit test passes."

### 4. The "Let It Guess" Anti-Pattern
**You say:** Nothing about your tech stack constraints
**AI does:** Guesses wrong Frappe CLI flags, wrong Beanie methods, wrong imports
**Instead:** Always include tech stack context or point to CLAUDE.md and docs/context/ files

---

## Progress Tracking

After each session, ask yourself:
- Did I achieve the ONE outcome? (yes/no)
- Did the AI need course correction? (how many times?)
- Was the scope right? (too big / just right / too small)
- What would I constrain differently next time?
