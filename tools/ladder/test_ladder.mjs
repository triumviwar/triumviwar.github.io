// The ladder's own tests, no network, no game:  node tools/ladder/test_ladder.mjs
// Glicko-2 against Glickman's worked example, the Steam calls against the fixtures (recorded answer shapes), tickets,
// and the store: a match result moves both ratings, files the cheat report, and a ban is in force until lifted.
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { rate, carryOver } from "./glicko2.mjs";
import { verifyTicket, steamGameBan } from "./steam.mjs";
import { makeTicket, hmacHex } from "./tickets.mjs";
import { openStore, PLACEMENT, MIGRATIONS } from "./store.mjs";
import { DatabaseSync } from "node:sqlite";
import { Limiter, cleanName, cleanText, isSid, isMatchId, oneOf, clientIp, readJson } from "./guard.mjs";
import { loadConfig, problems, parseRegions, readEnvFile } from "./config.mjs";
import { Readable } from "node:stream";

const HERE = path.dirname(fileURLToPath(import.meta.url));
let fails = 0;
const check = (name, ok, extra = "") => { console.log(`CHECK ${name} ${ok ? "OK" : "FAIL"} ${extra}`); if (!ok) fails++; };
const fx = (f) => JSON.parse(fs.readFileSync(path.join(HERE, "fixtures", f), "utf8"));
const fakeFetch = (routes, seen = []) => async (url, init) => {
  seen.push({ url, init });
  for (const [part, file] of routes) if (url.includes(part)) return { ok: true, status: 200, json: async () => fx(file) };
  return { ok: false, status: 404, json: async () => ({}) };
};

// ---- Glicko-2: the paper's example (r 1500 rd 200 vs 1400/30 win, 1550/100 loss, 1700/300 loss)
const g = rate({ r: 1500, rd: 200, vol: 0.06 }, [{ r: 1400, rd: 30, s: 1 }, { r: 1550, rd: 100, s: 0 }, { r: 1700, rd: 300, s: 0 }]);
check("glicko2_paper_example", Math.abs(g.r - 1464.06) < 0.1 && Math.abs(g.rd - 151.52) < 0.1 && Math.abs(g.vol - 0.05999) < 0.0001, `${g.r.toFixed(2)} ${g.rd.toFixed(2)} ${g.vol.toFixed(5)}`);
const w = rate({ r: 1500, rd: 350, vol: 0.06 }, [{ r: 1500, rd: 350, s: 1 }]);
check("glicko2_new_player_win_moves_a_lot", w.r > 1600 && w.rd < 350, `${w.r.toFixed(0)}`);
const co = carryOver({ r: 1900, rd: 60, vol: 0.06 });
check("season_carry_over_halfway", co.r === 1700 && co.rd > 60, JSON.stringify(co));

// ---- Steam, with recorded answers
const cfg = { key: "K", appid: "4000000", identity: "triumviwar-ladder" };
const seen = [];
const ok = await verifyTicket(cfg, "14000000a1b2c3d4e5f60708", fakeFetch([["AuthenticateUserTicket", "auth_ok.json"], ["CheckAppOwnership", "owns_yes.json"]], seen));
check("steam_ticket_ok", ok.sid === "76561198000000001", JSON.stringify(ok));
check("steam_ticket_sends_identity_and_key", seen[0].url.includes("identity=triumviwar-ladder") && seen[0].url.includes("key=K") && seen[0].url.includes("partner.steam-api.com"), seen[0].url);
const refused = async (routes, want) => { try { await verifyTicket(cfg, "14000000a1b2c3d4e5f60708", fakeFetch(routes)); return "accepted"; } catch (e) { return String(e.message).includes(want) ? "ok" : e.message; } };
check("steam_bad_ticket_refused", (await refused([["AuthenticateUserTicket", "auth_error.json"]], "refused")) === "ok");
check("steam_publisher_banned_refused", (await refused([["AuthenticateUserTicket", "auth_publisherbanned.json"]], "banned")) === "ok");
check("steam_no_game_refused", (await refused([["AuthenticateUserTicket", "auth_ok.json"], ["CheckAppOwnership", "owns_no.json"]], "does not own")) === "ok");
check("steam_not_set_up_refused", await verifyTicket({ key: "", appid: "" }, "00").then(() => false, () => true));
check("steam_garbage_ticket_refused", await verifyTicket(cfg, "not hex!", fakeFetch([])).then(() => false, () => true));
const bseen = [];
const ban = await steamGameBan(cfg, "76561198000000001", "map hack", 365 * 86400, true, fakeFetch([["ReportPlayerCheating", "report_ok.json"], ["RequestPlayerGameBan", "ban_ok.json"]], bseen));
const banBody = new URLSearchParams(bseen[1].init.body);
check("steam_game_ban_report_then_ban", ban.reportid === "1234567890123" && bseen[1].url.includes("RequestPlayerGameBan") && banBody.get("reportid") === "1234567890123" && banBody.get("delayban") === "true" && banBody.get("duration") === String(365 * 86400), bseen.map((s) => s.url.split("/")[4]).join(" -> "));

// ---- tickets (the GDScript side, LadderTicket, is checked by tools/test_ladder_ticket.gd with a ticket made here)
const t = makeTicket("s3cret-s3cret-s3cret", "m_1", "76561190000000001", 1);
const [b64, sig] = t.split(".");
check("ticket_signed", sig === hmacHex("s3cret-s3cret-s3cret", b64));
check("ticket_body", JSON.parse(Buffer.from(b64.replace(/-/g, "+").replace(/_/g, "/"), "base64").toString()).seat === 1);

// ---- the store
const dbp = path.join(fs.mkdtempSync(path.join(os.tmpdir(), "ladder-")), "t.db");
const st = openStore(dbp);
const A = "76561190000000001", B = "76561190000000002";
st.touchPlayer(A, "Alice", "dev"); st.touchPlayer(B, "Bruno", "dev");
st.newMatch({ id: "m_x", room: "ROOMROOMRO", map: "hollowfen", seed: 1, region: "eu", sid0: A, sid1: B, f0: "crown", f1: "brood" });
const res = st.finish({ match: "m_x", outcome: "win", winner_seat: 0, length: 300, replay: "/x/m_x.hfr", map: "hollowfen",
  players: [{ faction: "crown" }, { faction: "brood" }], audit: { 0: { cmds: 90, impossible: 6, foreign: 1, flood: 30, why: { "not yours": 6 } } } });
check("result_moves_ratings", res.d0 > 0 && res.d1 < 0, JSON.stringify(res));
check("result_files_flagged_report", res.flagged.includes(A) && st.reports().length === 1);
check("result_only_once", st.finish({ match: "m_x", outcome: "win", winner_seat: 1 }).error !== undefined);
check("placement_not_on_board", st.leaderboard().length === 0 && st.rank(A) === null);
for (let i = 0; i < PLACEMENT; i++) {
  st.newMatch({ id: "m_" + i, room: "R", map: "m", seed: 1, region: "eu", sid0: A, sid1: B, f0: "crown", f1: "brood" });
  st.finish({ match: "m_" + i, outcome: "win", winner_seat: 0, players: [{ faction: "crown" }, { faction: "brood" }] });
}
const lb = st.leaderboard();
check("leaderboard_after_placement", lb.length === 2 && lb[0].sid === A && lb[0].faction === "crown" && st.rank(A) === 1, JSON.stringify(lb.map((r) => [r.name, r.rating, r.faction])));
check("leaderboard_by_faction", st.leaderboard("brood").length === 1 && st.leaderboard("clockwork").length === 0);
st.ban(A, "test", "m_x", 0, "t", false);
check("ban_in_force", !!st.activeBan(A));
st.unban(A, "appeal accepted");
check("unban_lifts_it", !st.activeBan(A));
st.ban(B, "short", "", -1, "t", false);   // (days < 0 never happens from the CLI; a 0 or less is for good)
check("ban_for_good", !!st.activeBan(B) && st.activeBan(B).until === null);
st.newSeason("Season 2");
const s2 = st.rating(A);
check("new_season_carries_over", s2.games === 0 && s2.r > 1500 && s2.r < st.rating(A, 1).r, `${s2.r.toFixed(0)} from ${st.rating(A, 1).r.toFixed(0)}`);

// ---- schema migrations: a prototype (0.34.0) database is upgraded in place, its data kept, a copy made first
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "ladder-mig-"));
const oldp = path.join(tmp, "old.db");
const od = new DatabaseSync(oldp);
od.exec(MIGRATIONS[0]);
od.prepare("INSERT INTO seasons (name, start) VALUES ('Season 1', 1)").run();
od.prepare("INSERT INTO players (sid, name, provider, created, last_seen, owner) VALUES (?, 'Old', 'dev', 1, 1, '')").run(A);
od.close();
const up = openStore(oldp);
check("migration_upgrades_old_database", up.schema() === MIGRATIONS.length && up.player(A)?.name === "Old" && fs.existsSync(oldp + `.before-v${MIGRATIONS.length}.bak`), `schema ${up.schema()}`);
const again = openStore(oldp);
check("migration_runs_once", again.schema() === MIGRATIONS.length);
check("database_check_ok", up.check());
const newer = new DatabaseSync(path.join(tmp, "newer.db")); newer.exec(`PRAGMA user_version = ${MIGRATIONS.length + 5}`); newer.close();
check("newer_database_refused", (() => { try { openStore(path.join(tmp, "newer.db")); return false; } catch (e) { return /newer/.test(e.message); } })());
const bk = up.backup(path.join(tmp, "copy.db"));
check("backup_is_a_working_database", openStore(bk).player(A)?.name === "Old");

// ---- players' reports and seasons
const st2 = openStore(path.join(tmp, "r.db"));
st2.touchPlayer(A, "Alice", "dev"); st2.touchPlayer(B, "Bruno", "dev");
st2.newMatch({ id: "m_rep1", room: "R", map: "m", seed: 1, region: "eu", sid0: A, sid1: B, f0: "crown", f1: "brood" });
const rp = st2.playerReport(B, "m_rep1", "abuse", "said bad things");
check("player_report_files_against_the_other_player", rp.ok && rp.sid === A && st2.playerReportsAgainst(A).length === 1);
check("player_report_once_per_match", !!st2.playerReport(B, "m_rep1", "abuse", "again").error);
check("player_report_only_own_matches", !!st2.playerReport("76561190000000099", "m_rep1", "abuse", "").error);
check("live_match_found_for_rejoin", st2.liveMatchOf(A)?.id === "m_rep1" && st2.liveMatchOf("76561190000000099") === undefined);
const s1 = st2.season();
const s2b = st2.newSeason("Season 2", 2000000000);
check("new_season_closes_the_last", st2.seasonById(s1.id).ends > 0 && s2b.ends === 2000000000 && st2.seasons().length === 2);
check("past_season_rating_read_without_making_one", st2.ratingIf(B, s2b.id) === null);

// ---- input checks and rate limits
check("names_cleaned", cleanName("  Al<script>ice  ") === "Alscriptice" && cleanName("") === null && cleanName("x".repeat(40)).length === 24);
check("text_cleaned", cleanText("a\u0000b\u0007c", 5) === "abc" && cleanText("y".repeat(900), 500).length === 500);
check("ids_checked", isSid("76561198000000001") && !isSid("7656119800000000") && isMatchId("m_abc123") && !isMatchId("m_../../x"));
check("choices_checked", oneOf("crown", ["crown"], "f") === "crown" && oneOf(undefined, ["crown"], "f", "crown") === "crown" && (() => { try { oneOf("x", ["crown"], "f"); return false; } catch { return true; } })());
let clk = 0;
const lim = new Limiter(3, 3, () => clk);
const took = [lim.take("ip"), lim.take("ip"), lim.take("ip"), lim.take("ip")];
clk = 1;
check("rate_limit_bucket", took.join() === "true,true,true,false" && lim.take("ip") && !lim.take("ip") && lim.take("other"), took.join());
check("forwarded_address_only_behind_our_proxy", clientIp({ headers: { "x-forwarded-for": "1.1.1.1, 2.2.2.2" }, socket: { remoteAddress: "::ffff:10.0.0.1" } }, true) === "2.2.2.2"
  && clientIp({ headers: { "x-forwarded-for": "1.1.1.1" }, socket: { remoteAddress: "::ffff:10.0.0.1" } }, false) === "10.0.0.1");
const body = (s) => { const r = Readable.from([Buffer.from(s)]); return r; };
check("json_body_read", (await readJson(body('{"a":1}'))).a === 1);
check("json_body_not_object_refused", await readJson(body("[1]")).then(() => false, (e) => e.code === 400));
check("json_body_too_big_refused", await readJson(body("x".repeat(20000))).then(() => false, (e) => e.code === 413));

// ---- settings
const cf = loadConfig([], { LADDER_SECRET: "s".repeat(40), STEAM_PUBLISHER_KEY: "K", STEAM_APP_ID: "4000000", LADDER_REGIONS: "eu,na=wss://na.example.com|https://na.example.com/ping",
  LADDER_RELAY_PUBLIC: "wss://relay.example.com", LADDER_PUBLIC_URL: "https://ladder.example.com/" });
check("config_regions", cf.regions.length === 2 && cf.regions[0].relay === "wss://relay.example.com" && cf.regions[0].ping === "https://ladder.example.com/ping" && cf.regions[1].relay === "wss://na.example.com", JSON.stringify(cf.regions));
check("config_production_ok", problems(cf).length === 0, problems(cf).join("; "));
check("config_short_secret_refused", problems(loadConfig([], { LADDER_SECRET: "short", STEAM_PUBLISHER_KEY: "K", STEAM_APP_ID: "1234" })).length > 0);
check("config_no_steam_refused_without_dev", problems(loadConfig([], { LADDER_SECRET: "s".repeat(40) })).some((p) => p.includes("STEAM")));
check("config_dev_with_steam_key_refused", problems(loadConfig(["--dev"], { LADDER_SECRET: "s".repeat(40), STEAM_PUBLISHER_KEY: "K", STEAM_APP_ID: "4000000" })).some((p) => p.includes("DEV")));
check("config_bad_number_refused", (() => { try { loadConfig([], { LADDER_PORT: "abc" }); return false; } catch { return true; } })());
check("config_bad_region_refused", (() => { try { parseRegions("eu,../x", "", ""); return false; } catch { return true; } })());
const envf = path.join(tmp, "ladder.env");
fs.writeFileSync(envf, "# a comment\nLADDER_PORT=9999\nLADDER_SECRET='quoted-secret'\nALREADY=file\n");
const envo = { ALREADY: "env" };
readEnvFile(envf, envo);
check("env_file_read", envo.LADDER_PORT === "9999" && envo.LADDER_SECRET === "quoted-secret" && envo.ALREADY === "env");

console.log(fails ? `LADDER ${fails} FAILED` : "LADDER ALL OK");
process.exit(fails ? 1 : 0);
