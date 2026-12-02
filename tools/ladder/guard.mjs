// The ladder's small helpers: the log, the rate limits and the checks on what players send.
import fs from "node:fs";

// ------------------------------------------------------------------ the log
// One line per event to stdout (docker / systemd keep it): "2026-12-02T10:00:00Z INFO login 7656... ok" or, with
// LADDER_LOG_FORMAT=json, {"t":..., "lvl":..., "msg":..., ...fields}. Secrets and tickets are never logged.
const LEVELS = { debug: 10, info: 20, warn: 30, error: 40 };
export function makeLog(format = "text", level = "info", out = process.stdout) {
  const min = LEVELS[level] || 20;
  const write = (lvl, msg, fields = {}) => {
    if ((LEVELS[lvl] || 20) < min) return;
    const t = new Date().toISOString().replace(/\.\d+Z$/, "Z");
    if (format === "json") out.write(JSON.stringify({ t, lvl, msg, ...fields }) + "\n");
    else {
      const extra = Object.entries(fields).map(([k, v]) => `${k}=${typeof v === "string" ? v : JSON.stringify(v)}`).join(" ");
      out.write(`${t} ${lvl.toUpperCase().padEnd(5)} ${msg}${extra ? " " + extra : ""}\n`);
    }
  };
  const log = (msg, f) => write("info", msg, f);
  log.debug = (m, f) => write("debug", m, f);
  log.info = log;
  log.warn = (m, f) => write("warn", m, f);
  log.error = (m, f) => write("error", m, f);
  return log;
}

// ------------------------------------------------------------------ rate limits
// A token bucket per key (an address, a player): `n` requests, refilled evenly over `per` seconds. take() is false when
// the bucket is empty (the server answers 429 with Retry-After). Old buckets are forgotten.
export class Limiter {
  constructor(n, per, clock = () => Date.now() / 1000) { this.n = n; this.per = per; this.clock = clock; this.b = new Map(); }
  take(key, cost = 1) {
    const t = this.clock();
    let s = this.b.get(key);
    if (!s) { s = { tok: this.n, t }; this.b.set(key, s); }
    s.tok = Math.min(this.n, s.tok + ((t - s.t) * this.n) / this.per);
    s.t = t;
    if (s.tok < cost) return false;
    s.tok -= cost;
    return true;
  }
  // seconds until one request is allowed again
  wait(key) { const s = this.b.get(key); return s ? Math.max(1, Math.ceil(((1 - s.tok) * this.per) / this.n)) : 0; }
  sweep() { const t = this.clock(); for (const [k, s] of this.b) if (t - s.t > this.per * 2) this.b.delete(k); }
}

// The caller's address: the socket's, or (only behind our own reverse proxy: LADDER_TRUST_PROXY=1) the last address
// the proxy added to X-Forwarded-For (the first ones can be written by anybody).
export function clientIp(req, trustProxy) {
  if (trustProxy) {
    const xf = String(req.headers["x-forwarded-for"] || "").split(",").map((s) => s.trim()).filter(Boolean);
    if (xf.length) return xf[xf.length - 1];
  }
  return String(req.socket?.remoteAddress || "?").replace(/^::ffff:/, "");
}

// ------------------------------------------------------------------ what players send
export class BadInput extends Error { constructor(m, code = 400) { super(m); this.code = code; } }

const MAX_BODY = 16 * 1024;        // no request of ours needs more (a Steam ticket is ~1-2 KB of hex)

// The body as JSON ({} when empty); refuses big bodies, other content and non-objects.
export function readJson(req, max = MAX_BODY) {
  return new Promise((ok, no) => {
    let size = 0;
    const parts = [];
    req.on("data", (d) => {
      size += d.length;
      if (size > max) { parts.length = 0; no(new BadInput("request too large", 413)); return; }   // (the rest is read and dropped: the answer gets out)
      parts.push(d);
    });
    req.on("end", () => {
      const s = Buffer.concat(parts).toString("utf8");
      if (!s.trim()) return ok({});
      try {
        const d = JSON.parse(s);
        if (d === null || typeof d !== "object" || Array.isArray(d)) return no(new BadInput("the body must be a JSON object"));
        ok(d);
      } catch { no(new BadInput("the body is not JSON")); }
    });
    req.on("error", () => no(new BadInput("request broken")));
  });
}
// The raw body (the match hosts' signed messages: the signature is over the exact bytes).
export function readRaw(req, max = 256 * 1024) {
  return new Promise((ok, no) => {
    let size = 0;
    const parts = [];
    req.on("data", (d) => { size += d.length; if (size > max) no(new BadInput("request too large", 413)); else parts.push(d); });
    req.on("end", () => ok(Buffer.concat(parts).toString("utf8")));
    req.on("error", () => no(new BadInput("request broken")));
  });
}

export const isSid = (s) => /^7656119\d{10}$/.test(String(s));
export const isMatchId = (s) => /^m_[a-z0-9]{4,32}$/.test(String(s));
// A display name: letters, digits, space and _ . - only, 24 at most; null when nothing is left.
export const cleanName = (s) => String(s ?? "").normalize("NFC").replace(/[^\p{L}\p{N} _.\-]/gu, "").replace(/\s+/g, " ").trim().slice(0, 24) || null;
// Free text a person will read (appeals, reports): no control characters, at most `max` characters.
export const cleanText = (s, max) => String(s ?? "").replace(/[\u0000-\u0008\u000b-\u001f\u007f]/g, "").trim().slice(0, max);
export function oneOf(v, list, name, dflt) {
  if (v === undefined || v === null || v === "") { if (dflt !== undefined) return dflt; throw new BadInput(`${name} is missing`); }
  if (!list.includes(v)) throw new BadInput(`${name} must be one of: ${list.join(", ")}`);
  return v;
}

// ------------------------------------------------------------------ small file helpers
export function dirSize(dir) {
  let n = 0;
  try { for (const f of fs.readdirSync(dir)) { try { n += fs.statSync(dir + "/" + f).size; } catch { /* gone */ } } } catch { /* none */ }
  return n;
}
