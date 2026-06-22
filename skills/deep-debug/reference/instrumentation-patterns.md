# Instrumentation Patterns

Copy-paste-ready log-call snippets for common languages. Every pattern is:

- **Non-blocking / fire-and-forget** — never blocks the host app.
- **Fail-safe** — if the collector is down, the app keeps working.
- **Schema-compliant** — emits a payload matching `log-schema.md`.

Before using any pattern, replace:

- `<COLLECTOR_URL>` with the `url` value from `.deep-debug/session.json`.
- `<SESSION_ID>` with the `sessionId` value from the same file.

Put each snippet inside sentinel markers in the source file.

---

## JavaScript / TypeScript (Node.js)

```js
// #region DEBUG
try {
  fetch("<COLLECTOR_URL>", {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({
      id: `log_${Date.now()}_${Math.random().toString(36).slice(2, 6)}`,
      timestamp: Date.now(),
      sessionId: "<SESSION_ID>",
      runId: "run1",
      hypothesisId: "H1",
      location: "src/file.js:42",
      message: "short label",
      data: {
        userId,
        userIdIsNull: userId == null,
        cartTotal,
        cartTotalIsNull: cartTotal == null,
      },
    }),
  }).catch(() => {});
} catch (_) {}
// #endregion DEBUG
```

Notes: `fetch` is globally available in Node 18+. For older Node, use
`http.request` in a try/catch. The `.catch(() => {})` and outer try-catch
ensure a dead collector never throws.

---

## JavaScript (browser)

Same as Node.js but `fetch` is always available. Additionally wrap in a
check so it is skipped when offline:

```js
// #region DEBUG
try {
  if (navigator.onLine) {
    fetch("<COLLECTOR_URL>", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        id: `log_${Date.now()}_${Math.random().toString(36).slice(2, 6)}`,
        timestamp: Date.now(),
        sessionId: "<SESSION_ID>",
        runId: "run1",
        hypothesisId: "H2",
        location: "src/components/Cart.tsx:88",
        message: "cart render",
        data: { items: items.length, itemsIsNull: items == null },
      }),
      keepalive: true,
    }).catch(() => {});
  }
} catch (_) {}
// #endregion DEBUG
```

`keepalive: true` lets the log survive page navigation.

---

## Python 3

```python
# #region DEBUG
try:
    import json as _dbg_json
    import time as _dbg_time
    import threading as _dbg_threading
    import urllib.request as _dbg_urlreq
    import random as _dbg_random

    def _dbg_send(payload):
        try:
            req = _dbg_urlreq.Request(
                "<COLLECTOR_URL>",
                data=_dbg_json.dumps(payload).encode("utf-8"),
                headers={"Content-Type": "application/json"},
                method="POST",
            )
            _dbg_urlreq.urlopen(req, timeout=0.5)
        except Exception:
            pass

    _dbg_threading.Thread(
        target=_dbg_send,
        args=({
            "id": f"log_{int(_dbg_time.time() * 1000)}_{_dbg_random.randint(1000, 9999)}",
            "timestamp": int(_dbg_time.time() * 1000),
            "sessionId": "<SESSION_ID>",
            "runId": "run1",
            "hypothesisId": "H1",
            "location": "app/payment.py:70",
            "message": "discount lookup",
            "data": {
                "userId": user_id,
                "userIdIsNull": user_id is None,
                "discountCode": discount_code,
                "discountCodeIsNull": discount_code is None,
            },
        },),
        daemon=True,
    ).start()
except Exception:
    pass
# #endregion DEBUG
```

Notes: Runs the HTTP call in a daemon thread so the main code path never
waits on it. All imports are prefixed `_dbg_` to avoid clashing with user
code.

---

## Go

```go
// #region DEBUG
go func() {
	defer func() { recover() }()
	body, _ := json.Marshal(map[string]interface{}{
		"id":           fmt.Sprintf("log_%d_%d", time.Now().UnixMilli(), rand.Intn(10000)),
		"timestamp":    time.Now().UnixMilli(),
		"sessionId":    "<SESSION_ID>",
		"runId":        "run1",
		"hypothesisId": "H1",
		"location":     "internal/cart/handler.go:55",
		"message":      "order validation",
		"data": map[string]interface{}{
			"orderID":       orderID,
			"orderIDIsNull": orderID == "",
			"itemCount":     len(items),
		},
	})
	client := &http.Client{Timeout: 500 * time.Millisecond}
	req, _ := http.NewRequest("POST", "<COLLECTOR_URL>", bytes.NewReader(body))
	req.Header.Set("Content-Type", "application/json")
	_, _ = client.Do(req)
}()
// #endregion DEBUG
```

Requires imports: `encoding/json`, `fmt`, `time`, `math/rand`, `net/http`,
`bytes`. Put these in a separate sentinel block at the top of the file if
they are not already imported.

---

## Java

```java
// #region DEBUG
new Thread(() -> {
    try {
        String body = String.format(
            "{\"id\":\"log_%d_%d\",\"timestamp\":%d,\"sessionId\":\"%s\"," +
            "\"runId\":\"run1\",\"hypothesisId\":\"H1\"," +
            "\"location\":\"src/Payment.java:70\",\"message\":\"discount lookup\"," +
            "\"data\":{\"userId\":\"%s\",\"userIdIsNull\":%s}}",
            System.currentTimeMillis(), (int)(Math.random() * 10000),
            System.currentTimeMillis(), "<SESSION_ID>",
            userId == null ? "" : userId, userId == null
        );
        java.net.HttpURLConnection conn =
            (java.net.HttpURLConnection) new java.net.URL("<COLLECTOR_URL>").openConnection();
        conn.setRequestMethod("POST");
        conn.setConnectTimeout(500);
        conn.setReadTimeout(500);
        conn.setDoOutput(true);
        conn.setRequestProperty("Content-Type", "application/json");
        conn.getOutputStream().write(body.getBytes());
        conn.getInputStream().close();
    } catch (Exception ignored) {}
}).start();
// #endregion DEBUG
```

Notes: Fully-qualified `java.net.*` names avoid import edits. For complex
`data` objects, consider adding a sentinel-wrapped import for a JSON library
(Jackson, Gson) and using it instead of String.format.

---

## Ruby

```ruby
# #region DEBUG
Thread.new do
  begin
    require "net/http"
    require "json"
    require "uri"
    uri = URI.parse("<COLLECTOR_URL>")
    payload = {
      id: "log_#{(Time.now.to_f * 1000).to_i}_#{rand(10000)}",
      timestamp: (Time.now.to_f * 1000).to_i,
      sessionId: "<SESSION_ID>",
      runId: "run1",
      hypothesisId: "H1",
      location: "app/payment.rb:42",
      message: "discount lookup",
      data: {
        userId: user_id,
        userIdIsNull: user_id.nil?,
      },
    }
    Net::HTTP.post(uri, payload.to_json, "Content-Type" => "application/json")
  rescue StandardError
  end
end
# #endregion DEBUG
```

---

## PHP

```php
// #region DEBUG
try {
    $payload = json_encode([
        "id" => "log_" . intval(microtime(true) * 1000) . "_" . rand(1000, 9999),
        "timestamp" => intval(microtime(true) * 1000),
        "sessionId" => "<SESSION_ID>",
        "runId" => "run1",
        "hypothesisId" => "H1",
        "location" => "src/Payment.php:42",
        "message" => "discount lookup",
        "data" => [
            "userId" => $userId,
            "userIdIsNull" => $userId === null,
        ],
    ]);
    $ctx = stream_context_create([
        "http" => [
            "method" => "POST",
            "header" => "Content-Type: application/json\r\n",
            "content" => $payload,
            "timeout" => 0.5,
            "ignore_errors" => true,
        ],
    ]);
    @file_get_contents("<COLLECTOR_URL>", false, $ctx);
} catch (Throwable $_) {}
// #endregion DEBUG
```

Synchronous but short-timeout; PHP has no easy built-in async HTTP. For
long-running PHP processes consider pcntl_fork for true fire-and-forget.

---

## C# (.NET)

```csharp
// #region DEBUG
System.Threading.Tasks.Task.Run(() => {
    try {
        using var client = new System.Net.Http.HttpClient {
            Timeout = System.TimeSpan.FromMilliseconds(500)
        };
        var payload = System.Text.Json.JsonSerializer.Serialize(new {
            id = $"log_{System.DateTimeOffset.UtcNow.ToUnixTimeMilliseconds()}_{new System.Random().Next(10000)}",
            timestamp = System.DateTimeOffset.UtcNow.ToUnixTimeMilliseconds(),
            sessionId = "<SESSION_ID>",
            runId = "run1",
            hypothesisId = "H1",
            location = "Services/PaymentService.cs:42",
            message = "discount lookup",
            data = new {
                userId = userId,
                userIdIsNull = userId == null,
            },
        });
        var content = new System.Net.Http.StringContent(payload,
            System.Text.Encoding.UTF8, "application/json");
        client.PostAsync("<COLLECTOR_URL>", content).Wait();
    } catch { }
});
// #endregion DEBUG
```

---

## General rules for all languages

1. **Always wrap in try/catch (or equivalent).** A dead collector must not
   throw into the host app.
2. **Prefer async / background thread.** The log call must not block the
   caller.
3. **Short timeout.** 500ms is plenty for a localhost POST. Longer timeouts
   mean slow apps while debugging.
4. **No new imports at top of file without sentinel markers.** If a pattern
   needs extra imports, put them in their own sentinel-wrapped block at the
   top of the file. The cleanup script will remove them.
5. **Never leak secrets.** The log file is archived. Do not log passwords,
   API keys, tokens, or PII.
6. **One log call per instrumentation point.** Do not loop-log inside tight
   loops without bounds — you'll flood the collector.
