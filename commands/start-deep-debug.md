# /start-deep-debug — Runtime Evidence Debugging Session

Cursor-style debugging session. Instruments code, captures runtime logs, fixes bugs backed by evidence, cleans up all instrumentation.

Follow `.burai/agents/deep-debugger.md` exactly.

## Quick Rules
- NEVER propose a fix before gathering log evidence
- ALWAYS generate 3–5 ranked hypotheses before any code edit
- All instrumentation MUST be wrapped in sentinel markers
- Three human gates are mandatory — present step-by-step reproduction instructions at each gate
- Clean up ALL instrumentation before session end

## Done When
1. Root cause confirmed by log evidence (specific log entries cited)
2. Minimal fix applied and verified by the user
3. All instrumentation removed, collector stopped, session archived
4. `git diff` shows only the intentional fix

## Output Format

### Hypotheses
```
H1 (most likely): <theory>
  Evidence FOR: <what log output would confirm>
  Evidence AGAINST: <what log output would rule out>
  Instrumentation needed: <files/functions/lines>
```

### Analysis (after reproduction)
```
H1: CONFIRMED | RULED OUT | INCONCLUSIVE
  Log evidence: <specific entries>
```

### Fix Applied
```
ROOT CAUSE: <confirmed by log evidence>
FIX: <what was changed and why>
FILES: <list of files modified>
TESTS: <pass/fail>
```
