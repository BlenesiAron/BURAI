# /deep-debug — Runtime Evidence Debugging Mode

A hypothesis-driven, runtime-evidence-based debugging loop inspired by Cursor's
Debug Mode. The invoking agent uses this skill to gather real runtime data
before proposing a fix, instead of reasoning from static code alone.

This skill is project-agnostic. It reads project-specific context from
`.burai/skills/debug/SKILL.md` at the start of every session.

---

## When to use this skill

Use this skill when static code analysis is not enough to identify a root cause.
Typical signals:

- The bug is reproducible but the cause is not obvious from reading the code.
- Suspected race conditions, null vs empty string, encoding, async ordering,
  state corruption, cache issues, or timing-dependent behavior.
- Previous static investigation produced multiple plausible hypotheses and you
  need evidence to choose between them.

Do NOT use this skill for:

- Syntax errors, type errors, or compile errors (fix directly).
- Bugs that cannot be reproduced locally by the user (this skill requires
  reproducibility).
- Bugs in remote/production code that cannot be instrumented without a deploy.

---

## Iron Laws

These rules are non-negotiable. Violating any of them corrupts the loop.

1. **Never propose a fix before gathering runtime evidence.**
2. **Always generate 3–5 ranked hypotheses before any code edit.** Each
   hypothesis must include explicit evidence criteria — what log output would
   confirm it and what would rule it out.
3. **Every instrumentation edit must be wrapped in sentinel markers.** See
   "Sentinel Markers" below. Cleanup depends on these markers being exact.
4. **Every log call must carry a `hypothesisId`.** Logs without a hypothesis
   tag are useless for analysis.
5. **Three human gates are mandatory.** Stop and wait for the user at (a)
   reproduce-with-instrumentation, (b) reproduce-with-fix, (c) mark-fixed.
   Never auto-advance past these gates.
6. **Target root cause, not symptom.** The fix must address why the bug
   happens, not mask its visible effect.
7. **Always clean up before returning control.** The repo must be in the same
   state it was at session start, except for the intentional fix.

---

## The Loop

```
0. Load Context
1. Describe
2. Hypothesize
3. Prepare Transport
4. Instrument
5. Reproduce        <- GATE 1
6. Analyze
7. Fix
8. Verify           <- GATE 2
9. Mark Fixed       <- GATE 3
10. Cleanup
```

### Phase 0 — Load Context

Before anything else, read `.burai/skills/debug/SKILL.md` for project-specific context:
stack, log conventions, known failure modes, entry points, common gotchas.
Use this context to inform hypothesis generation and instrumentation
placement. If the file does not exist, proceed without project context but
warn the user.

### Phase 1 — Describe

The user describes the bug. Collect:

- Expected behavior.
- Actual behavior.
- Exact reproduction steps.
- Environment (OS, runtime versions, relevant config).
- Anything already tried.

If any of these are missing, ask once. Do not start instrumenting on a vague
description — vague input produces vague hypotheses.

### Phase 2 — Hypothesize

Produce a ranked list of 3–5 hypotheses. Format:

```
H1 (most likely): <one-sentence root cause theory>
  Evidence FOR: <what log output would confirm this>
  Evidence AGAINST: <what log output would rule this out>
  Instrumentation needed: <which files/functions/lines to log>

H2: ...
H3: ...
```

Rank by likelihood given (a) the user's description and (b) the project
context from `../debug/SKILL.md`. Prefer hypotheses that can be distinguished
by a small number of log points. If two hypotheses require the same logs,
merge them.

Show the hypothesis list to the user before moving on. Do not ask for
approval unless the user explicitly asked for a review gate here — the user
invoked this skill precisely so the agent can proceed autonomously through
instrumentation.

### Phase 3 — Prepare Transport

Run `scripts/start_collector.sh` to start the HTTP log collector. This script:

- Auto-detects whether Python 3 or Node.js is available.
- Picks a free port for this session.
- Starts the collector in the background.
- Writes connection details to `.deep-debug/session.json` including:
  - `port` (the chosen free port)
  - `url` (full URL including port)
  - `pid` (collector process ID for later shutdown)
  - `logPath` (absolute path where entries are written)
  - `sessionId` (unique per session)

Read `.deep-debug/session.json` immediately after starting. You will embed
the `url` value into every instrumentation point in the next phase.

Abort the session if the collector fails to start. Do not fall back to any
other transport — this skill is HTTP-only by design.

### Phase 4 — Instrument

Edit source files to add log calls at the points identified in each
hypothesis. Every single instrumentation point must be:

- Wrapped in sentinel markers (see "Sentinel Markers" below).
- Tagged with the hypothesis IDs it tests in the log payload.
- A non-blocking, best-effort HTTP call. A failing log must NEVER break the
  application.

**Language-specific patterns** are in `reference/instrumentation-patterns.md`.
Follow them exactly. They are designed to be fire-and-forget so a dead
collector cannot crash the user's app.

**Log payload schema** is in `reference/log-schema.md`. Every call must emit
valid JSON matching that schema.

After instrumentation, briefly summarize to the user: which files were
edited, how many instrumentation points, which hypotheses they test.

### Phase 5 — Reproduce (GATE 1)

Stop. Ask the user to reproduce the bug. Your message must include:

- Any restart instruction the user needs (e.g., restart their dev server,
  rebuild, reload the page).
- The exact reproduction steps (restate them back to the user).
- A reminder to report when done.

Do not proceed until the user confirms reproduction is complete.

### Phase 6 — Analyze

Read the collector log file at the path recorded in `.deep-debug/session.json`.

Use `scripts/tail_logs.sh` to filter by hypothesis or by recent run. Do not
dump the entire file into context — it can be large. Read selectively:

- `scripts/tail_logs.sh H1` — show only H1-tagged entries.
- `scripts/tail_logs.sh --last-run` — show only the most recent reproduction.
- `scripts/tail_logs.sh --summary` — show counts by hypothesis and by location.

For each hypothesis, state one of:

- **CONFIRMED**: Evidence-for criteria met. Cite specific log entries.
- **RULED OUT**: Evidence-against criteria met. Cite specific log entries.
- **INCONCLUSIVE**: Need more/different instrumentation. Say why.

If all hypotheses are INCONCLUSIVE, go back to Phase 2 and generate new
hypotheses informed by what you did learn. Do not guess a fix.

If one hypothesis is CONFIRMED, proceed.

### Phase 7 — Fix

Propose a minimal, targeted fix addressing the confirmed root cause.

- Small is better. Aim for the smallest change that removes the cause.
- Do not refactor. Do not clean up unrelated issues. Do not "improve" nearby
  code. The session's only goal is fixing the specific confirmed bug.
- Do not remove instrumentation yet. Keep it in place for verification.

Apply the fix. Report what you changed.

### Phase 8 — Verify (GATE 2)

Stop. Ask the user to reproduce the bug again with the fix in place. Include:

- Restart instructions if needed.
- The same reproduction steps as before.

After the user reproduces, re-read the log file. Compare:

- Pre-fix logs for the confirmed hypothesis.
- Post-fix logs for the same hypothesis.

The evidence-for criteria for the confirmed hypothesis should no longer
appear. If it still appears, the fix did not work. Go back to Phase 7 with
the new evidence.

### Phase 9 — Mark Fixed (GATE 3)

Stop. Ask the user explicitly: "Does the bug appear fixed on your end?"

- If user says NO: go back to Phase 2. New hypotheses, new instrumentation.
  Keep the existing instrumentation or expand it, as appropriate.
- If user says YES: proceed to cleanup.

Do not skip this gate. Log evidence and user-perceived correctness are not
always the same — there may be regressions the user notices that the logs do
not capture.

### Phase 10 — Cleanup

Run, in order:

1. `scripts/cleanup.sh` — strips every `#region DEBUG` … `#endregion DEBUG`
   block from every file in the repo. This is a mechanical text operation,
   not an LLM edit.
2. `scripts/stop_collector.sh` — reads the PID from `.deep-debug/session.json`
   and terminates the collector. Preserves the log file.
3. Archive `.deep-debug/session.json` and the log file under
   `.deep-debug/archive/<timestamp>/` for later reference. Do NOT delete them.

After cleanup, verify:

- `git diff` (or equivalent) shows only the intentional fix — no sentinel
  markers, no stray log calls, no import changes for the logging.
- The collector process is no longer running.

If any instrumentation remains in the diff after cleanup, stop and report to
the user. Do not attempt LLM-based cleanup — cleanup must be mechanical.

Report completion: "Debug session complete. Fix applied. Repo is clean."

---

## Sentinel Markers

Every instrumentation block in source code MUST be wrapped in sentinel
markers, exactly as shown:

- Languages using `//` comments (JS, TS, Java, C, C++, C#, Go, Rust, Swift,
  Kotlin, Dart):

  ```
  // #region DEBUG
  <any number of lines>
  // #endregion DEBUG
  ```

- Languages using `#` comments (Python, Ruby, Shell, YAML, R, Perl):

  ```
  # #region DEBUG
  <any number of lines>
  # #endregion DEBUG
  ```

- Languages using `--` comments (SQL, Lua, Haskell):

  ```
  -- #region DEBUG
  <any number of lines>
  -- #endregion DEBUG
  ```

- HTML-style (HTML, Vue SFC, Svelte, XML):

  ```
  <!-- #region DEBUG -->
  <any number of lines>
  <!-- #endregion DEBUG -->
  ```

**Rules for sentinel markers:**

1. Markers must be on their own line, with no code before or after on the
   same line.
2. Every `#region DEBUG` must have a matching `#endregion DEBUG` in the same
   file.
3. Do not nest DEBUG regions.
4. Do not add anything between the markers that is not instrumentation (no
   real logic changes).
5. If you need to add an import to support instrumentation (e.g., Python
   `import urllib.request`), put the import itself inside its own sentinel
   block at the top of the file. Cleanup will remove the import along with
   the rest of the block.

Cleanup is a regex-based text operation. It will not understand context. If
you break these rules, cleanup will either miss instrumentation (leaving
garbage in the repo) or remove too much (deleting real code). Both are bad.

---

## Scripts

All scripts live in `scripts/` next to this file.

- **`start_collector.sh`** — Starts the HTTP log collector. Auto-picks free
  port, auto-detects Python 3 or Node.js runtime. Writes session metadata to
  `.deep-debug/session.json`. Usage: `./scripts/start_collector.sh`
- **`stop_collector.sh`** — Reads PID from session.json, terminates the
  collector, preserves logs. Usage: `./scripts/stop_collector.sh`
- **`cleanup.sh`** — Mechanically removes all sentinel-marked blocks from
  the repo. Runs on every source file. Usage: `./scripts/cleanup.sh`
- **`tail_logs.sh`** — Query helper for the log file. Usage:
  `./scripts/tail_logs.sh [H1|H2|...|--last-run|--summary]`

The collector implementations are `scripts/collector.py` (Python) and
`scripts/collector.js` (Node.js). `start_collector.sh` picks one at runtime.

---

## Reference files

- **`reference/log-schema.md`** — the JSON schema every log payload must
  follow. Read before instrumenting.
- **`reference/instrumentation-patterns.md`** — copy-paste-ready log call
  snippets for common languages (Python, JS/TS, Go, Java, Ruby, PHP, C#).
  All are non-blocking and fail-safe.

---

## Failure modes and how to handle them

**The collector fails to start.** Abort the session immediately. Tell the
user. Do not attempt instrumentation without a working transport.

**Instrumented app crashes.** A log call broke something. Run `cleanup.sh`
immediately, then re-read `reference/instrumentation-patterns.md` and try
again with a stricter fail-safe pattern. Instrumentation must never crash
the host app.

**Bug not reproducing.** If the user reports they cannot reproduce the bug,
the skill cannot help. Stop the session, run cleanup, tell the user this
skill requires local reproducibility.

**Log file empty after reproduction.** Either instrumentation is not on the
code path the user is exercising, or the collector URL is wrong. Check the
session.json `url` matches what's in the instrumentation, then go back to
Phase 2 with revised hypotheses about which code path actually runs.

**User closes the session mid-loop (agent crash, network loss, user
abandonment).** On next invocation, the skill must check for a stale
`.deep-debug/session.json`. If found, prompt the user: "A previous debug
session was not cleaned up. Clean up now?" If yes, run `cleanup.sh` and
`stop_collector.sh` before starting fresh.

---

## What this skill does NOT do

- No remote/production debugging. Instrumentation requires local source
  edits that take effect immediately.
- No modification to application logic beyond sentinel-wrapped logging.
- No opinion on the user's project structure, build system, or language
  choice. Patterns are provided for common languages; extend as needed.
- No cleanup by LLM editing. Cleanup is mechanical text removal only.
