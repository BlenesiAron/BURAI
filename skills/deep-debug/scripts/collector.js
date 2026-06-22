#!/usr/bin/env node
/**
 * Deep-debug HTTP log collector (Node.js implementation).
 *
 * Usage:
 *   node collector.js <port> <log_path> <session_id>
 *
 * Listens on 127.0.0.1:<port> for POST requests with JSON bodies.
 * Appends each request body as a line to <log_path> (JSONL format).
 *
 * Minimal, stdlib-only (no npm deps).
 */

const http = require("http");
const fs = require("fs");
const path = require("path");

const MAX_BODY_BYTES = 1048576;
const MAX_LOG_FILE_BYTES = 104857600;

function main() {
  if (process.argv.length !== 5) {
    console.error("usage: collector.js <port> <log_path> <session_id>");
    process.exit(2);
  }

  const port = parseInt(process.argv[2], 10);
  const logPath = path.resolve(process.argv[3]);
  const sessionId = process.argv[4];

  // Ensure log dir and file exist.
  fs.mkdirSync(path.dirname(logPath), { recursive: true });
  if (!fs.existsSync(logPath)) fs.writeFileSync(logPath, "");

  const server = http.createServer((req, res) => {
    if (req.method === "GET" && (req.url === "/" || req.url === "/health")) {
      res.writeHead(200, { "Content-Type": "application/json" });
      res.end(JSON.stringify({ status: "ok", sessionId }));
      return;
    }

    if (req.method !== "POST") {
      res.writeHead(404);
      res.end();
      return;
    }

    let chunks = [];
    let totalBytes = 0;
    let aborted = false;

    req.on("data", (c) => {
      totalBytes += c.length;
      if (totalBytes > MAX_BODY_BYTES) {
        aborted = true;
        res.writeHead(413, { "Content-Type": "text/plain" });
        res.end("Request body too large.");
        req.destroy();
        return;
      }
      chunks.push(c);
    });

    req.on("end", () => {
      if (aborted) return;
      const raw = Buffer.concat(chunks).toString("utf-8");
      let line;
      try {
        const obj = JSON.parse(raw);
        if (obj.sessionId !== sessionId) obj._warning = "sessionId mismatch";
        line = JSON.stringify(obj);
      } catch (e) {
        line = JSON.stringify({
          _error: `invalid JSON: ${e.message}`,
          _raw: raw.slice(0, 2000),
        });
      }
      try {
        const stats = fs.statSync(logPath);
        if (stats.size > MAX_LOG_FILE_BYTES) {
          res.writeHead(507, { "Content-Type": "text/plain" });
          res.end("Log file size limit exceeded.");
          return;
        }
      } catch (_) {
        // stat failed — proceed (file may not exist yet)
      }
      try {
        fs.appendFileSync(logPath, line + "\n");
        res.writeHead(204);
        res.end();
      } catch (_) {
        res.writeHead(500, { "Content-Type": "text/plain" });
        res.end("Internal collector error.");
      }
    });
    req.on("error", () => {
      if (!res.headersSent) {
        res.writeHead(500, { "Content-Type": "text/plain" });
        res.end("Internal collector error.");
      }
    });
  });

  function shutdown() {
    server.close(() => process.exit(0));
    // Hard exit after 1s if close hangs.
    setTimeout(() => process.exit(0), 1000).unref();
  }

  process.on("SIGTERM", shutdown);
  process.on("SIGINT", shutdown);

  server.listen(port, "127.0.0.1", () => {
    // Announce readiness so start_collector.sh can detect startup.
    console.log(`READY port=${port} pid=${process.pid} log=${logPath}`);
  });
}

main();
