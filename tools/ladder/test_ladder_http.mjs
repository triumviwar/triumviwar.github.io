// The ladder service over real HTTP, with a stand-in match host (fake_match_host.mjs) instead of Godot: quick (about
// 20 s), no game needed.   node tools/ladder/test_ladder_http.mjs
// Sign-in, refusals of bad input, the queue and a match, REJOIN while the match is in play, the result, REPORT A
// PLAYER, seasons, the leaderboard, health and readiness, the rate limit, a stop that lets the match in play finish,
// and a public server that refuses to start without Steam (or with the DEV sign-in next to a Steam key).
import { spawn, spawnSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));
let fails = 0;
const check = (name, ok, extra = "") => { console.log(`CHECK ${name} ${ok ? "OK" : "FAIL"} ${extra}`); if (!ok) fails++; };
const wait = (s) => new Promise((ok) => setTimeout(ok, s * 1000));
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "ladder-http-"));
// a free port (a ladder left over from a broken run must not answer for this one)
const net = await import("node:net");
const free = (p) => new Promise((ok) => { const s = net.createServer().once("error", () => ok(false)).listen(p, "0.0.0.0", () => s.close(() => ok(true))); });
let PORT = 8890 + Math.floor(Math.random() * 80);
while (!(await free(PORT) && await free(PORT + 1) && await free(PORT + 2) && await free(PORT + 3))) PORT += 4;
const L = `http://127.0.0.1:${PORT}`;
const fake = path.join(HERE, "fake_match_host.mjs");
fs.chmodSync(fake, 0o755);
const env = { ...process.env, LADDER_SECRET: "t".repeat(40), LADDER_DATA: tmp, FAKE_LENGTH: "5", FAKE_REJOIN: "1", LADDER_LOG_LEVEL: "info",
  LADDER_REGIONS: "eu,na", NODE_NO_WARNINGS: "1" };
delete env.STEAM_PUBLISHER_KEY; delete env.STEAM_APP_ID; delete env.LADDER_DEV;
const logf = fs.openSync(path.join(tmp, "ladder.log"), "w");
const lad = spawn(process.execPath, [path.join(HERE, "ladder.mjs"), "--dev", "--port", String(PORT), "--godot", fake, "--max-matches", "2"],
  { env, stdio: ["ignore", logf, logf] });
let exited = null;
lad.on("exit", (c) => { exited = c; });
process.on("exit", () => { try { lad.kill("SIGKILL"); } catch { /* gone */ } });
process.on("uncaughtException", (e) => { console.log("CHECK crashed FAIL " + String(e.stack || e).split("\n")[0]); process.exit(1); });
process.on("unhandledRejection", (e) => { console.log("CHECK crashed FAIL " + String(e && e.stack || e).split("\n")[0]); process.exit(1); });

async function api(method, p, body, token, raw) {
  const h = { "Content-Type": "application/json" };
  if (token) h.Authorization = "Bearer " + token;
  const r = await fetch(L + p, { method, headers: h, body: raw !== undefined ? raw : body ? JSON.stringify(body) : undefined });
  let d = {}; try { d = await r.json(); } catch { /* empty */ }
  return { code: r.status, d };
}
for (let i = 0; i < 40; i++) { try { await fetch(L + "/health"); break; } catch { await wait(0.25); } }

const A = "76561190000000401", B = "76561190000000402", Cc = "76561190000000403";
const h = await api("GET", "/health");
check("health", h.code === 200 && h.d.ok && h.d.dev === true, JSON.stringify(h.d));
const rd = await api("GET", "/ready");
check("ready_with_a_match_host", rd.code === 200 && rd.d.godot === "4.7.fake" && rd.d.schema >= 2, JSON.stringify(rd.d));
const rg = await api("GET", "/regions");
check("regions_listed_with_ping", rg.d.regions?.length === 2 && rg.d.regions[1].id === "na", JSON.stringify(rg.d));
check("ping", (await api("GET", "/ping")).d.ok === true);

check("login_bad_json_refused", (await api("POST", "/login", null, null, "{nope")).code === 400);
check("login_unknown_provider_refused", (await api("POST", "/login", { provider: "google" })).code === 400);
check("login_huge_body_refused", (await api("POST", "/login", null, null, JSON.stringify({ provider: "dev", x: "y".repeat(40000) }))).code === 413);
check("login_not_a_steamid_refused", (await api("POST", "/login", { provider: "dev", id: "123" })).code === 400);
const la = await api("POST", "/login", { provider: "dev", id: A, name: "Alice<b>" });
const lb = await api("POST", "/login", { provider: "dev", id: B, name: "Bruno" });
const lc = await api("POST", "/login", { provider: "dev", id: Cc, name: "Carla" });
const [ta, tb, tc] = [la.d.token, lb.d.token, lc.d.token];
check("login_dev", !!ta && !!tb && la.d.name === "Aliceb" && la.d.placement === 5, JSON.stringify(la.d));
check("signed_out_refused", (await api("GET", "/me")).code === 401 && (await api("GET", "/me", null, "f".repeat(48))).code === 401);
check("queue_bad_faction_refused", (await api("POST", "/queue", { faction: "dragons" }, ta)).code === 400);
check("queue_bad_region_refused", (await api("POST", "/queue", { region: "mars" }, ta)).code === 400);
check("queue_other_version_refused", (await api("POST", "/queue", { version: "0.0.1" }, ta)).code === 409);
check("queue_a", (await api("POST", "/queue", { faction: "crown", region: "eu" }, ta)).d.state === "searching");
check("queue_b", (await api("POST", "/queue", { faction: "brood", region: "eu" }, tb)).d.state === "searching");
let fa = {};
for (let i = 0; i < 30 && fa.state !== "found"; i++) { await wait(0.5); fa = (await api("GET", "/queue", null, ta)).d; }
check("match_found_with_ticket", fa.state === "found" && /^m_/.test(fa.match) && fa.ticket?.includes(".") && fa.room?.length === 10 && fa.opponent?.name === "Bruno", JSON.stringify({ ...fa, ticket: "..." }));
const MID = fa.match;
const again = await api("POST", "/queue", { faction: "crown" }, ta);
check("queue_while_in_a_match_refused", again.code === 409 && again.d.live === MID, JSON.stringify(again.d));
const me1 = await api("GET", "/me", null, ta);
check("me_shows_the_live_match", me1.d.live === MID, String(me1.d.live));
const rj = await api("GET", "/rejoin", null, ta);
check("rejoin_gives_a_fresh_ticket", rj.d.state === "found" && rj.d.match === MID && rj.d.seat === fa.seat && rj.d.ticket && rj.d.relay, JSON.stringify({ ...rj.d, ticket: "..." }));
check("rejoin_nothing_for_others", (await api("GET", "/rejoin", null, tc)).d.state === "none");
const lg = fs.readFileSync(path.join(tmp, "ladder.log"), "utf8");
check("secret_not_on_the_match_hosts_command_line", lg.includes("secret given") && lg.includes("command line: false"));
let mv = {};
for (let i = 0; i < 30 && mv.state !== "done"; i++) { await wait(0.5); mv = (await api("GET", "/match/" + MID, null, ta)).d; }
check("result_recorded", mv.state === "done" && mv.result === "win" && mv.delta > 0, JSON.stringify(mv));
check("rejoin_counted", fs.readFileSync(path.join(tmp, "ladder.log"), "utf8").includes("came back after a dropped connection"));
check("rejoin_after_the_end_none", (await api("GET", "/rejoin", null, ta)).d.state === "none");
check("match_of_others_hidden", (await api("GET", "/match/" + MID, null, tc)).code === 404);
check("report_bad_reason_refused", (await api("POST", "/report", { match: MID, reason: "ugly" }, tb)).code === 400);
check("report_player", (await api("POST", "/report", { match: MID, reason: "cheating", text: "too fast" }, tb)).code === 200);
check("report_once", (await api("POST", "/report", { match: MID, reason: "cheating" }, tb)).code === 400);
check("report_others_match_refused", (await api("POST", "/report", { match: MID, reason: "abuse" }, tc)).code === 400);
const se = await api("GET", "/seasons", null, ta);
check("seasons_with_your_record", se.d.seasons?.length === 1 && se.d.seasons[0].current && se.d.seasons[0].you?.games === 1, JSON.stringify(se.d));
const lbd = await api("GET", "/leaderboard?faction=crown", null, ta);
check("leaderboard_answers", lbd.code === 200 && Array.isArray(lbd.d.rows) && lbd.d.you?.placement === 4, JSON.stringify(lbd.d.you));
check("leaderboard_unknown_season_404", (await api("GET", "/leaderboard?season=99")).code === 404);
const ap = await api("POST", "/appeal", { text: "hi" }, ta);
check("appeal_too_short_refused", ap.code === 400);
const internal = await fetch(L + "/internal/result", { method: "POST", headers: { "X-Ladder-Sig": "00" }, body: JSON.stringify({ match: MID, outcome: "win", winner_seat: 1 }) });
check("unsigned_result_refused", internal.status === 403);

// the stop: the match in play finishes first, new queues are refused meanwhile
await api("POST", "/queue", { faction: "crown" }, ta);
await api("POST", "/queue", { faction: "clockwork" }, tb);
let fb = {};
for (let i = 0; i < 30 && fb.state !== "found"; i++) { await wait(0.5); fb = (await api("GET", "/queue", null, tb)).d; }
lad.kill("SIGTERM");
await wait(0.6);
const drainQ = await api("POST", "/queue", { faction: "crown" }, tc);
const hd = await api("GET", "/health");
check("stopping_refuses_new_matches", drainQ.code === 503 && hd.d.draining === true, `${drainQ.code} ${JSON.stringify(hd.d)}`);
for (let i = 0; i < 40 && exited === null; i++) await wait(0.5);
const m2 = spawnSync("node", ["-e", `const {DatabaseSync}=require("node:sqlite");const d=new DatabaseSync(${JSON.stringify(path.join(tmp, "ladder.db"))});console.log(JSON.stringify(d.prepare("SELECT state FROM matches WHERE id=?").get(${JSON.stringify(fb.match || "")})))`], { encoding: "utf8", env });
check("stop_waited_for_the_match", exited === 0 && m2.stdout.includes('"done"'), `exit ${exited} ${m2.stdout.trim()}`);

// rate limit: the sign-in allows 10 a minute from one address
const lad2 = spawn(process.execPath, [path.join(HERE, "ladder.mjs"), "--dev", "--port", String(PORT + 1), "--godot", fake], { env: { ...env, LADDER_DATA: tmp + "/2" }, stdio: "ignore" });
for (let i = 0; i < 40; i++) { try { await fetch(`http://127.0.0.1:${PORT + 1}/health`); break; } catch { await wait(0.25); } }
const codes = [];
for (let i = 0; i < 14; i++) codes.push((await fetch(`http://127.0.0.1:${PORT + 1}/login`, { method: "POST", body: JSON.stringify({ provider: "dev", id: A }) })).status);
check("login_rate_limited", codes.slice(0, 10).every((c) => c === 200) && codes.slice(10).every((c) => c === 429), codes.join(","));
lad2.kill("SIGKILL");
process.on("exit", () => { try { lad2.kill("SIGKILL"); } catch { /* gone */ } });

// a public server's settings: no Steam and no DEV sign-in, or DEV next to a Steam key: it refuses to start
const noSteam = spawnSync(process.execPath, [path.join(HERE, "ladder.mjs"), "--port", String(PORT + 2), "--godot", fake], { env: { ...env, LADDER_DATA: tmp + "/3" }, encoding: "utf8", timeout: 20000 });
check("refuses_to_start_without_steam", noSteam.status === 1 && noSteam.stdout.includes("STEAM_PUBLISHER_KEY"), noSteam.stdout.trim().split("\n")[0]);
const devSteam = spawnSync(process.execPath, [path.join(HERE, "ladder.mjs"), "--dev", "--port", String(PORT + 3), "--godot", fake],
  { env: { ...env, LADDER_DATA: tmp + "/4", STEAM_PUBLISHER_KEY: "K", STEAM_APP_ID: "4000000" }, encoding: "utf8", timeout: 20000 });
check("refuses_dev_next_to_a_steam_key", devSteam.status === 1 && devSteam.stdout.includes("DEV"), devSteam.stdout.trim().split("\n")[0]);

console.log(fails ? `LADDER HTTP ${fails} FAILED (log: ${tmp}/ladder.log)` : "LADDER HTTP ALL OK");
process.exit(fails ? 1 : 0);
