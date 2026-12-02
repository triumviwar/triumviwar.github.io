// THE LADDER SERVICE for ranked play (docs/ranked_ladder.md for running it, docs/online_ranked.md for how ranked works).
// One small Node program (no packages: node:http, node:sqlite, node:child_process; Node 22.5+) beside the match hosts:
// sign-in (Steam; a DEV sign-in only on test servers), the 1v1 queue with regions, Glicko-2 ratings with placement
// matches and seasons, match records, rejoining a match after a dropped connection, players' reports, the ban list and
// the match hosts' cheat reports. It starts a match host (tools/server/match_server.gd) for every match it makes.
//
//   node tools/ladder/ladder.mjs [--dev] [--port 8790] [--db file] [--relay ws://127.0.0.1:8799] [--godot godot]
//        [--project <game folder>] [--max-matches 4] [--out <data folder>] [--env-file ladder.env]
// Every setting also comes from the environment: the list is at the top of tools/ladder/config.mjs.
import http from "node:http";
import crypto from "node:crypto";
import path from "node:path";
import fs from "node:fs";
import { spawn, spawnSync } from "node:child_process";
import { loadConfig, problems, summary } from "./config.mjs";
import { openStore, now, PLACEMENT, REPORT_REASONS } from "./store.mjs";
import { steamReady, verifyTicket } from "./steam.mjs";
import { hmacHex, makeTicket as mkTicket, sameSig } from "./tickets.mjs";
import { makeLog, Limiter, clientIp, BadInput, readJson, readRaw, isSid, isMatchId, cleanName, cleanText, oneOf } from "./guard.mjs";

let C;
try { C = loadConfig(); } catch (e) { console.error("ladder: " + e.message); process.exit(1); }
const log = makeLog(C.logFormat, C.logLevel);
const bad = problems(C);
if (bad.length) { for (const p of bad) log.error("cannot start: " + p); process.exit(1); }
fs.mkdirSync(C.data, { recursive: true });
fs.mkdirSync(C.backups, { recursive: true });
const store = openStore(C.db, log);
const steam = C.steam;
const STARTED = now();
const FACTIONS = ["crown", "brood", "clockwork", "random"];
const REGION_IDS = C.regions.map((r) => r.id);

// The game's version: matches are only made between players on the server's version (the queue says so otherwise).
const gameVersion = (() => {
  if (C.version) return C.version;
  try { return fs.readFileSync(path.join(C.project, "project.godot"), "utf8").match(/config\/version="([^"]+)"/)?.[1] || "dev"; }
  catch { return "dev"; }
})();
// Can this machine start a match host? (checked once at start; /ready says so)
const godotOk = (() => {
  try { const r = spawnSync(C.godot, ["--version"], { timeout: 20000, encoding: "utf8" }); return r.status === 0 ? String(r.stdout).trim() : ""; }
  catch { return ""; }
})();
if (!godotOk) log.warn("godot does not answer: no match can start", { godot: C.godot });

// ------------------------------------------------------------------ tickets and signatures (tickets.mjs)
const hmac = (s) => hmacHex(C.secret, s);
const makeTicket = (matchId, sid, seat) => mkTicket(C.secret, matchId, sid, seat);

// ------------------------------------------------------------------ the queue
const queue = new Map();     // sid -> {sid, faction, region, wide, joined, rating}
const found = new Map();     // sid -> {match, seat, relay, room, map, opponent, ready, over}
const procs = new Map();     // match id -> child process
let draining = false;        // a stop signal came: no new matches; the ones in play finish
const ROOM_ABC = "ABCDEFGHJKMNPQRSTUVWXYZ23456789";
const roomCode = () => Array.from(crypto.randomBytes(10), (b) => ROOM_ABC[b % ROOM_ABC.length]).join("");
const regionOf = (id) => C.regions.find((r) => r.id === id) || C.regions[0];

// The rating window a waiting player accepts: 150 points, growing 15 a second; other regions after 30 s (unless the
// player asked to stay in their own region).
const windowOf = (e, t) => 150 + 15 * (t - e.joined);
function pairUp() {
  if (draining || procs.size >= C.maxMatches) return;
  const t = now();
  const list = [...queue.values()].sort((a, b) => a.joined - b.joined);
  const taken = new Set();
  for (const a of list) {
    if (taken.has(a.sid) || procs.size >= C.maxMatches) continue;
    let best = null, bestGap = Infinity;
    for (const b of list) {
      if (b === a || taken.has(b.sid)) continue;
      const gap = Math.abs(a.rating - b.rating);
      const regionOk = a.region === b.region || (a.wide && b.wide && t - a.joined >= 30 && t - b.joined >= 30);
      if (!regionOk || gap > Math.max(windowOf(a, t), windowOf(b, t))) continue;
      if (gap < bestGap) { best = b; bestGap = gap; }
    }
    if (best) { taken.add(a.sid); taken.add(best.sid); startMatch(a, best); }
  }
}

function startMatch(a, b) {
  queue.delete(a.sid); queue.delete(b.sid);
  const id = "m_" + Date.now().toString(36) + crypto.randomBytes(3).toString("hex");
  const region = regionOf(a.region);
  const m = { id, room: roomCode(), map: C.maps[crypto.randomInt(C.maps.length)], seed: crypto.randomInt(2 ** 31 - 1),
    region: region.id, sid0: a.sid, sid1: b.sid, f0: a.faction, f1: b.faction };
  store.newMatch(m);
  // (the shared secret goes in the environment, not on the command line, where any user of the machine could read it)
  const args = ["--headless", "--path", C.project, "--script", "res://tools/server/match_server.gd", "--",
    `relay:${C.relay}`, `room:${m.room}`, `match:${id}`, `ladder:http://127.0.0.1:${C.port}`, `grace:${C.grace}`,
    `map:${m.map}`, `seed:${m.seed}`, `f0:${m.f0}`, `f1:${m.f1}`, `sid0:${m.sid0}`, `sid1:${m.sid1}`, `out:${C.data}`, ...C.extra];
  const p = spawn(C.godot, args, { stdio: ["ignore", "pipe", "pipe"], env: { ...process.env, MATCH_SECRET: C.secret } });
  procs.set(id, p);
  p.stdout.on("data", (d) => { for (const l of String(d).split("\n")) if (l.includes("[server]") || l.includes("SCRIPT ERROR")) log(`[match ${id}] ${l.trim().slice(0, 300)}`); });
  p.stderr.on("data", (d) => { const s = String(d).trim(); if (s.includes("ERROR")) log.warn(`[match ${id}] ${s.slice(0, 300)}`); });
  p.on("error", (e) => log.error("match host did not start", { match: id, error: String(e.message) }));
  p.on("exit", (code) => {
    procs.delete(id);
    const mm = store.match(id);
    if (mm && mm.state === "playing") { store.abort(id, `match host exited (${code}) without a result`); log.warn("match aborted: its host exited", { match: id, code }); }
    for (const sid of [m.sid0, m.sid1]) if (found.get(sid)?.match === id) found.get(sid).over = true;
  });
  for (const [seat, me, them] of [[0, a, b], [1, b, a]]) {
    const p2 = store.player(them.sid);
    found.set(me.sid, { ready: false, match: id, seat, relay: region.relay, room: m.room, region: region.id,
      map: m.map, opponent: { name: p2?.name || "?", faction: them.faction, rating: Math.round(them.rating) } });
  }
  log(`match ${id}: ${a.sid} (${a.faction}) v ${b.sid} (${b.faction}), room ${m.room}`, { region: region.id });
}

// ------------------------------------------------------------------ HTTP
const HEAD = { "Content-Type": "application/json; charset=utf-8", "Cache-Control": "no-store", "X-Content-Type-Options": "nosniff",
  "Access-Control-Allow-Origin": "*", "Access-Control-Allow-Headers": "Authorization, Content-Type",
  "Access-Control-Allow-Methods": "GET, POST, DELETE, OPTIONS" };
const send = (res, code, obj, extra = {}) => { if (res.headersSent) return; res.writeHead(code, { ...HEAD, ...extra }); res.end(JSON.stringify(obj)); };
const banned = (res, ban) => send(res, 403, { error: "banned", reason: ban.reason, until: ban.until, appeal: C.appeal });

const limits = Object.fromEntries(Object.entries(C.limits).map(([k, [n, per]]) => [k, new Limiter(n, per)]));
const limited = (res, which, key) => {
  if (limits[which].take(key)) return false;
  const wait = limits[which].wait(key);
  send(res, 429, { error: "Too many requests: wait a little and try again.", retry: wait }, { "Retry-After": String(wait) });
  return true;
};

function me(req) {
  const h = String(req.headers.authorization || "");
  return h.startsWith("Bearer ") && /^[0-9a-f]{48}$/.test(h.slice(7)) ? store.sidOf(h.slice(7)) : null;
}

function profile(sid) {
  const r = store.rating(sid);
  const season = store.season();
  const live = found.get(sid);
  return { sid, name: store.player(sid)?.name, season: season.name, season_ends: season.ends || null,
    rating: Math.round(r.r), rd: Math.round(r.rd), games: r.games, wins: r.wins, losses: r.losses, draws: r.draws,
    placement: Math.max(0, PLACEMENT - r.games), rank: store.rank(sid),
    live: live && !live.over && live.ready && store.match(live.match)?.state === "playing" ? live.match : null };
}

// One match as a player sees it: the result and their rating change.
function matchView(m, sid) {
  const seat = m.sid0 === sid ? 0 : 1;
  const r = m.outcome === "draw" ? "draw" : m.outcome === "win" ? (m.winner === seat ? "win" : "loss") : m.outcome || "";
  return { id: m.id, state: m.state, result: r, map: m.map, length: m.length, faction: seat ? m.f1 : m.f0,
    opp_faction: seat ? m.f0 : m.f1, opponent: store.player(seat ? m.sid0 : m.sid1)?.name || "?",
    delta: Math.round((seat ? m.d1 : m.d0) || 0), rating: (seat ? m.r1 : m.r0) == null ? null : Math.round(seat ? m.r1 : m.r0),
    placement: Math.max(0, PLACEMENT - store.rating(sid).games), ended: m.ended, created: m.created,
    forfeit: /forfeit/.test(String(m.note || "")) };
}

async function route(req, res, ip) {
  const url = new URL(req.url, "http://x");
  const p = url.pathname;
  if (req.method === "OPTIONS") return send(res, 204, {});
  // ---- the match hosts (signed with the shared secret; they run on this machine)
  if (p.startsWith("/internal/")) {
    if (req.method !== "POST") return send(res, 405, { error: "POST only" });
    const body = await readRaw(req);
    if (!sameSig(hmac(body), String(req.headers["x-ladder-sig"] || ""))) { log.warn("bad signature on " + p, { ip }); return send(res, 403, { error: "bad signature" }); }
    let d; try { d = JSON.parse(body); } catch { return send(res, 400, { error: "bad body" }); }
    const id = String(d.match || "");
    if (!isMatchId(id)) return send(res, 400, { error: "bad match id" });
    if (p === "/internal/ready") {
      for (const f of found.values()) if (f.match === id) f.ready = true;
      log(`${id}: the match host's room is open`);
      return send(res, 200, { ok: true });
    }
    if (p === "/internal/rejoined") {
      store.noteRejoin(id);
      log(`${id}: seat ${Number(d.seat)} came back after a dropped connection`);
      return send(res, 200, { ok: true });
    }
    if (p === "/internal/result") {
      const out = store.finish(d);
      log(`result ${id}: ${d.outcome} seat ${d.winner_seat} (${d.length}s)`, { d0: out.d0, d1: out.d1, note: d.end_note });
      for (const sid of out.flagged || []) log.warn(`REPORT flagged ${sid} in ${id}: see the admin tool (reports)`);
      return send(res, 200, out);
    }
    return send(res, 404, { error: "no such page" });
  }
  if (limited(res, "any", ip)) return;
  if (p === "/") return send(res, 200, { service: "Triumviwar ladder", ok: true, version: gameVersion });
  // liveness: the program answers and its database reads (docker's HEALTHCHECK, uptime monitors)
  if (p === "/health") {
    let db = false; try { db = !!store.season(); } catch { /* broken */ }
    return send(res, db ? 200 : 503, { ok: db, version: gameVersion, uptime: now() - STARTED, dev: C.dev, steam: steamReady(steam),
      matches: procs.size, max_matches: C.maxMatches, queue: queue.size, draining });
  }
  // readiness: it can also make matches (a match host starts, the database is sound)
  if (p === "/ready") {
    const why = [];
    if (!godotOk) why.push("godot does not answer");
    if (draining) why.push("stopping");
    try { if (!store.check()) why.push("database check failed"); } catch { why.push("database unreadable"); }
    return send(res, why.length ? 503 : 200, { ok: !why.length, why, godot: godotOk, schema: store.schema() });
  }
  if (p === "/ping") return send(res, 200, { ok: true, t: Date.now() });
  if (p === "/regions") return send(res, 200, { regions: C.regions.map((r) => ({ id: r.id, label: r.label, ping: r.ping })) });
  if (p === "/seasons" && req.method === "GET") {
    const sid = me(req);
    const cur = store.season().id;
    return send(res, 200, { seasons: store.seasons().map((s) => {
      const mine = sid ? store.ratingIf(sid, s.id) : null;
      return { id: s.id, name: s.name, start: s.start, ends: s.ends || null, current: s.id === cur,
        you: mine && mine.games > 0 ? { rating: Math.round(mine.r), games: mine.games, wins: mine.wins, losses: mine.losses, rank: store.rank(sid, s.id) } : null };
    }) });
  }
  if (p === "/login") {
    if (req.method !== "POST") return send(res, 405, { error: "POST only" });
    if (limited(res, "login", ip)) return;
    const d = await readJson(req);
    const provider = oneOf(d.provider, ["steam", "dev"], "provider");
    let sid, owner = "";
    const name = cleanName(d.name);
    if (provider === "dev") {
      if (!C.dev) return send(res, 403, { error: "the dev sign-in is off on this server" });
      if (!isSid(d.id)) return send(res, 400, { error: "not a SteamID64" });
      sid = String(d.id);
    } else {
      try { const v = await verifyTicket(steam, String(d.ticket || "")); sid = v.sid; owner = v.owner; }
      catch (e) { log("login refused", { ip, why: String(e.message || e) }); return send(res, 401, { error: String(e.message || e) }); }
    }
    const ban = store.activeBan(sid);
    if (ban) { log(`login refused, banned: ${sid}`); return banned(res, ban); }
    store.touchPlayer(sid, name, provider, owner);
    log("login", { sid, provider });
    return send(res, 200, { token: store.newSession(sid), ...profile(sid) });
  }
  if (p === "/leaderboard" && req.method === "GET") {
    const f = String(url.searchParams.get("faction") || "");
    const cur = store.season().id;
    const season = store.seasonById(Number(url.searchParams.get("season") || cur));
    if (!season) return send(res, 404, { error: "no such season" });
    const rows = store.leaderboard(FACTIONS.includes(f) ? f : "", 100, season.id);
    const sid = me(req);
    const mine = sid ? (season.id === cur ? store.rating(sid) : store.ratingIf(sid, season.id)) : null;
    return send(res, 200, { season: season.name, season_id: season.id, faction: f, current: season.id === cur,
      rows: rows.map(({ sid: s, ...r }) => ({ ...r, you: s === sid })),
      you: sid && mine ? { name: store.player(sid)?.name, rating: Math.round(mine.r), games: mine.games,
        placement: Math.max(0, PLACEMENT - mine.games), rank_here: rows.find((r) => r.sid === sid)?.rank || null } : null });
  }
  // ---- signed in from here
  const sid = me(req);
  if (!sid) return send(res, 401, { error: "sign in first" });
  const ban = store.activeBan(sid);
  if (ban) { queue.delete(sid); return banned(res, ban); }
  if (p === "/me") return send(res, 200, { ...profile(sid), history: store.history(sid, 20).map((m) => matchView(m, sid)) });
  if (p === "/queue" && req.method === "POST") {
    const d = await readJson(req);
    if (draining) return send(res, 503, { error: "The ranked server is restarting for an update: try again in a few minutes." });
    const faction = oneOf(d.faction, FACTIONS, "faction", "random");
    const region = oneOf(d.region, REGION_IDS, "region", REGION_IDS[0]);
    if (d.version !== undefined && String(d.version) !== gameVersion) return send(res, 409, { error: `the ranked servers run version ${gameVersion}: update the game` });
    const live = found.get(sid);
    if (live && !live.over) return send(res, 409, { error: "you are already in a match", live: live.match });
    found.delete(sid);
    queue.set(sid, { sid, faction, region, wide: d.wide !== false, joined: now(), rating: store.rating(sid).r });
    log.debug("queued", { sid, faction, region });
    return send(res, 200, { state: "searching", secs: 0 });
  }
  if (p === "/queue" && req.method === "DELETE") { queue.delete(sid); return send(res, 200, { state: "idle" }); }
  if (p === "/queue" && req.method === "GET") {
    const f = found.get(sid);
    if (f && !f.over) return send(res, 200, f.ready ? { state: "found", ...f, ticket: makeTicket(f.match, sid, f.seat) } : { state: "starting", opponent: f.opponent });
    const q = queue.get(sid);
    return send(res, 200, q ? { state: "searching", secs: now() - q.joined, players: queue.size } : { state: "idle" });
  }
  // REJOIN: the player's match is still being played (its connection dropped, the game was closed): a fresh seat ticket
  if (p === "/rejoin" && req.method === "GET") {
    const m = store.liveMatchOf(sid);
    const f = found.get(sid);
    if (!m || !f || f.match !== m.id || f.over || !procs.has(m.id)) return send(res, 200, { state: "none" });
    log("rejoin ticket", { sid, match: m.id });
    return send(res, 200, { state: "found", ...f, ticket: makeTicket(m.id, sid, f.seat) });
  }
  const mm = p.match(/^\/match\/([A-Za-z0-9_]+)$/);
  if (mm && req.method === "GET") {
    const m = store.match(mm[1]);
    if (!m || (m.sid0 !== sid && m.sid1 !== sid)) return send(res, 404, { error: "no such match" });
    return send(res, 200, matchView(m, sid));
  }
  // REPORT A PLAYER: the other player of one of your matches (looked at by a person: admin.mjs player-reports)
  if (p === "/report" && req.method === "POST") {
    if (limited(res, "report", sid)) return;
    const d = await readJson(req);
    if (!isMatchId(d.match)) throw new BadInput("match is missing");
    const reason = oneOf(d.reason, REPORT_REASONS, "reason");
    const r = store.playerReport(sid, String(d.match), reason, cleanText(d.text, 500));
    if (r.error) return send(res, 400, { error: r.error });
    log("player report", { by: sid, about: r.sid, match: d.match, reason });
    return send(res, 200, { ok: true });
  }
  if (p === "/appeal" && req.method === "POST") {
    if (limited(res, "appeal", sid)) return;
    const d = await readJson(req);
    const text = cleanText(d.text, 2000);
    if (text.length < 10) throw new BadInput("write a few words: what happened, and why the ban is wrong");
    store.appeal(sid, text);
    return send(res, 200, { ok: true });
  }
  return send(res, 404, { error: "no such page" });
}

const server = http.createServer((req, res) => {
  const t0 = Date.now();
  const ip = clientIp(req, C.trustProxy);
  res.on("finish", () => {
    const path0 = String(req.url).split("?")[0];
    const quiet = path0 === "/health" || path0 === "/ping" || (path0 === "/queue" && req.method === "GET");
    (quiet || res.statusCode < 400 ? log.debug : log)("http", { m: req.method, p: path0.slice(0, 60), s: res.statusCode, ms: Date.now() - t0, ip });
  });
  route(req, res, ip).catch((e) => {
    if (e instanceof BadInput) return send(res, e.code, { error: e.message });
    log.error("server error", { error: String(e.stack || e).slice(0, 500) });
    send(res, 500, { error: "server error" });
  });
});
server.requestTimeout = 20000;
server.headersTimeout = 15000;
server.keepAliveTimeout = 30000;

// ------------------------------------------------------------------ housekeeping
setInterval(pairUp, 1000);
// a match host that never reported (crashed, killed): its match is aborted after an hour and a half
setInterval(() => { for (const m of store.playing()) if (!procs.has(m.id) && now() - m.created > 5400) store.abort(m.id, "no result"); }, 60000);
setInterval(() => { for (const l of Object.values(limits)) l.sweep(); }, 60000);
setInterval(() => {
  const n = store.cleanSessions();
  for (const [s, f] of found) if (f.over && !procs.has(f.match) && now() - (store.match(f.match)?.created || 0) > 7200) found.delete(s);
  if (n) log.debug("old sign-ins removed", { n });
}, 3600000);

// The daily backup (a consistent copy while the ladder runs; the newest LADDER_BACKUP_KEEP are kept) and the old
// replays' clean-up (the privacy policy: 90 days; a banned player's are kept as evidence).
let lastBackupDay = "";
function backupNow() {
  const stamp = new Date().toISOString().slice(0, 16).replace(/[-:]/g, "").replace("T", "-");
  const f = path.join(C.backups, `ladder-${stamp}.db`);
  store.backup(f);
  const all = fs.readdirSync(C.backups).filter((x) => /^ladder-.*\.db$/.test(x)).sort();
  for (const old of all.slice(0, Math.max(0, all.length - C.backupKeep))) fs.rmSync(path.join(C.backups, old), { force: true });
  log("database backed up", { to: f });
  return f;
}
setInterval(() => {
  const d = new Date();
  const day = d.toISOString().slice(0, 10);
  if (C.backupHour < 0 || d.getUTCHours() !== C.backupHour || lastBackupDay === day) return;
  lastBackupDay = day;
  try { backupNow(); } catch (e) { log.error("backup failed", { error: String(e.message) }); }
  if (C.replayDays > 0) {
    let n = 0;
    for (const r of store.oldReplays(C.replayDays)) {
      if (r.replay && path.resolve(r.replay).startsWith(C.data)) { fs.rmSync(r.replay, { force: true }); n++; }
      store.clearReplay(r.id);
    }
    if (n) log("old replays deleted", { n, older_than_days: C.replayDays });
  }
}, 60000);

// ------------------------------------------------------------------ start and stop
for (const m of store.playing()) store.abort(m.id, "the ladder restarted");
server.listen(C.port, C.host, () => {
  log(`listening on ${C.host}:${C.port}${C.dev ? " (DEV sign-in ON: never on a public server)" : ""}`, summary(C));
});

// A stop signal (docker stop, systemctl stop, Ctrl+C): stop making matches, let the ones in play finish (at most
// LADDER_DRAIN_SECS), then close. A second signal stops at once.
function stop(sig) {
  if (draining) { log.warn("second stop signal: closing now", { matches: procs.size }); for (const p of procs.values()) p.kill("SIGTERM"); process.exit(0); }
  draining = true;
  queue.clear();
  log(`${sig}: no new matches; waiting for ${procs.size} in play (at most ${C.drainSecs} s)`);
  const t0 = now();
  const iv = setInterval(() => {
    if (procs.size > 0 && now() - t0 < C.drainSecs) return;
    clearInterval(iv);
    for (const p of procs.values()) p.kill("SIGTERM");
    server.close();
    try { store.db.close(); } catch { /* closed */ }
    log("stopped");
    process.exit(0);
  }, 500);
}
process.on("SIGTERM", () => stop("SIGTERM"));
process.on("SIGINT", () => stop("SIGINT"));
