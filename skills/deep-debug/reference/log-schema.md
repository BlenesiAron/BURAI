# Log Payload Schema

Every instrumentation point emits exactly one JSON object per log call. The
collector accepts these via `POST <url>` with `Content-Type: application/json`.

---

## Schema

```json
{
  "id": "log_<unix_ms>_<random_short>",
  "timestamp": 1765444581954,
  "sessionId": "<from .deep-debug/session.json>",
  "runId": "run1",
  "hypothesisId": "H1,H2",
  "location": "path/to/file.ext:42",
  "message": "short human-readable label",
  "data": {
    "<varName1>": "<value>",
    "<varName1>IsNull": false,
    "<varName2>": 42
  }
}
```

---

## Field rules

### `id` (required, string)

Unique per log call within a session. Format:
`log_<unix_milliseconds>_<short_random_token>`. Example:
`log_1765444581954_a3f9`. Any collision-free scheme is acceptable; this one
is simple and sortable.

### `timestamp` (required, integer)

Unix epoch in milliseconds. Used to order events and correlate with user
actions. Use the logging language's current-time primitive (`Date.now()`,
`time.time()*1000`, etc.).

### `sessionId` (required, string)

Copy the `sessionId` value from `.deep-debug/session.json`. Used by the
collector and by `tail_logs.sh --last-run` to group entries from the same
debug session.

### `runId` (required, string)

Identifier for a single reproduction attempt. Convention: `run1`, `run2`,
etc. Increment when the user reproduces the bug a new time. The agent
rewrites this value in instrumentation before each Gate-1 and Gate-2
reproduction so pre-fix and post-fix logs are distinguishable. If the agent
doesn't know which run it is, use the current Unix seconds as the runId.

### `hypothesisId` (required, string)

Comma-separated list of hypothesis IDs this log line tests. Examples:
`"H1"`, `"H2,H3"`, `"H1,H2,H4"`. This is how the analyze phase maps
observations back to hypotheses. A log without a `hypothesisId` is junk —
it does not test anything and should not exist.

### `location` (required, string)

File path relative to repo root, plus line number. Format: `path:line`.
Example: `src/payment/checkout.js:147`. The agent embeds this as a string
literal at instrumentation time — it does not need to be runtime-accurate.

### `message` (required, string)

Short human-readable label, ideally one phrase. Examples: `"cart total
computed"`, `"discount lookup returned"`, `"auth token refresh attempted"`.
Not a sentence, not a paragraph. Think of it as a tag the analyze phase
will grep for.

### `data` (required, object)

Key-value map of variable names to their values at this point in execution.

**For every variable you log, also include a companion `<name>IsNull`
boolean.** This matters because `null`, empty string, `undefined`,
`NaN`, and missing-field all look the same in a flat log dump. Being
explicit prevents hours of debugging the debugger.

Examples:

```json
"data": {
  "userId": "u_12345",
  "userIdIsNull": false,
  "cartTotal": 0,
  "cartTotalIsNull": false,
  "discountCode": "",
  "discountCodeIsNull": false,
  "couponLookup": null,
  "couponLookupIsNull": true
}
```

If a value is a complex object (not a primitive), serialize it to JSON and
store the string. Do not let the HTTP body balloon — keep each `data`
object under a few KB.

---

## Non-payload concerns

- **Always include all required fields.** Missing fields make the analyze
  phase guess. Guessing defeats the whole skill.
- **Never include secrets.** Do not log passwords, API keys, full auth
  tokens, credit card numbers, or PII you wouldn't put in a GitHub issue.
  The log file lives in the repo and gets archived.
- **Keep data objects small.** A 50-line object dumped at every call will
  flood the analyze phase. If you need to log a large structure, log its
  shape (keys, length, type) not its full content.
- **Use stable field names.** If the same variable is logged from two
  points, use the same key both times. The analyze phase will correlate by
  key.
