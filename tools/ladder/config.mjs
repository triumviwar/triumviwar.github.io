// The ladder's settings, all from the environment (a production server keeps them in one file, ladder.env; see
// tools/ladder/deploy/ladder.env.example and docs/ranked_ladder.md). Command-line switches still work for tests and
// override the environment. Nothing secret is ever printed: summary() masks it.
//
// Required on a real server:
//   LADDER_SECRET          32+ random characters, shared with the match hosts (signs seats and results)
//   STEAM_PUBLISHER_KEY    the publisher Web API key (server side only), and STEAM_APP_ID the game's App ID
// Usual:
//   LADDER_PORT (8790)     LADDER_HOST (0.0.0.0)    LADDER_DATA (tools/ladder/data: database, results, replays, backups)
//   LADDER_RELAY           the relay the match hosts join (ws://relay:8799 in docker-compose)
//   LADDER_RELAY_PUBLIC    the relay address the players are given (wss://relay.example.com)
//   LADDER_PUBLIC_URL      this ladder's own public address (https://ladder.example.com; the region ping uses it)
//   LADDER_REGIONS         regions this server takes, "eu" or "eu,na" (each may give its own relay and ping address:
//                          "eu=wss://relay-eu.example.com|https://ladder-eu.example.com/ping,na=...")
//   LADDER_MAX_MATCHES (4) LADDER_GODOT (godot)     LADDER_PROJECT (the game folder)
//   LADDER_MAPS            ranked map pool, comma list (random_1v1)
//   LADDER_APPEAL          where a banned player is told to appeal (a page or an e-mail address)
//   LADDER_TRUST_PROXY=1   behind Caddy / nginx: the player's address is the X-Forwarded-For one (rate limits)
//   LADDER_LOG_FORMAT      text (default) or json;  LADDER_LOG_LEVEL debug / info (default) / warn / error
//   LADDER_BACKUP_HOUR (4) the hour (UTC) of the daily database backup; LADDER_BACKUP_KEEP (14) how many are kept
//   LADDER_REPLAY_DAYS (90) replays older than this are deleted (a banned player's are kept)
//   LADDER_GRACE (60)      seconds a player who drops out of a match has to come back before it counts as a forfeit
//   LADDER_DRAIN_SECS (1800) on a stop signal: refuse new matches and wait this long at most for the ones in play
//   LADDER_DEV=1 (or --dev) the DEV sign-in (anyone may claim any made-up SteamID64): tests only, NEVER public
//   LADDER_ENV_FILE        a file of KEY=value lines read first (default: none; docker-compose passes the env itself)
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const HERE = path.dirname(fileURLToPath(import.meta.url));

// KEY=value lines ("#" comments, optional quotes). Values already in the environment win.
export function readEnvFile(file, env = process.env) {
  if (!file || !fs.existsSync(file)) return 0;
  let n = 0;
  for (const raw of fs.readFileSync(file, "utf8").split(/\r?\n/)) {
    const line = raw.trim();
    if (!line || line.startsWith("#")) continue;
    const i = line.indexOf("=");
    if (i <= 0) continue;
    const k = line.slice(0, i).trim();
    let v = line.slice(i + 1).trim();
    if ((v.startsWith('"') && v.endsWith('"')) || (v.startsWith("'") && v.endsWith("'"))) v = v.slice(1, -1);
    if (!(k in env)) { env[k] = v; n++; }
  }
  return n;
}

const REGION_NAMES = { eu: "EUROPE", na: "N. AMERICA", sa: "S. AMERICA", asia: "ASIA", oce: "OCEANIA", af: "AFRICA" };

// "eu" / "eu,na" / "eu=wss://r|https://p/ping,na" -> [{id, label, relay, ping}]
export function parseRegions(s, relayPublic, publicUrl) {
  const out = [];
  for (const part of String(s || "eu").split(",").map((x) => x.trim()).filter(Boolean)) {
    const [id, rest = ""] = part.split("=");
    const [relay = "", ping = ""] = rest.split("|");
    const rid = id.trim().toLowerCase();
    if (!/^[a-z]{2,8}$/.test(rid)) throw new Error(`LADDER_REGIONS: "${id}" is not a region name (2 to 8 letters)`);
    out.push({ id: rid, label: REGION_NAMES[rid] || rid.toUpperCase(), relay: relay.trim() || relayPublic,
      ping: ping.trim() || (publicUrl ? publicUrl.replace(/\/$/, "") + "/ping" : "") });
  }
  return out;
}

export function loadConfig(argv = process.argv.slice(2), env = process.env) {
  const opt = (k, d) => { const i = argv.indexOf("--" + k); return i >= 0 && i + 1 < argv.length ? argv[i + 1] : d; };
  const envFile = opt("env-file", env.LADDER_ENV_FILE || "");
  if (envFile) readEnvFile(envFile, env);
  const num = (name, v, lo, hi) => {
    const n = Number(v);
    if (!Number.isFinite(n) || n < lo || n > hi) throw new Error(`${name} must be a number from ${lo} to ${hi} (got "${v}")`);
    return n;
  };
  const data = path.resolve(opt("out", env.LADDER_DATA || env.LADDER_OUT || path.join(HERE, "data")));
  const relay = opt("relay", env.LADDER_RELAY || "ws://127.0.0.1:8799");
  const relayPublic = env.LADDER_RELAY_PUBLIC || relay;
  const publicUrl = (env.LADDER_PUBLIC_URL || "").replace(/\/$/, "");
  const c = {
    dev: argv.includes("--dev") || env.LADDER_DEV === "1",
    host: env.LADDER_HOST || "0.0.0.0",
    port: num("LADDER_PORT", opt("port", env.LADDER_PORT || env.PORT || 8790), 1, 65535),
    data,
    db: path.resolve(opt("db", env.LADDER_DB || path.join(data, "ladder.db"))),
    backups: path.resolve(env.LADDER_BACKUPS || path.join(data, "backups")),
    relay, relayPublic, publicUrl,
    godot: opt("godot", env.LADDER_GODOT || env.GODOT || "godot"),
    project: path.resolve(opt("project", env.LADDER_PROJECT || path.resolve(HERE, "../.."))),
    maxMatches: num("LADDER_MAX_MATCHES", opt("max-matches", env.LADDER_MAX_MATCHES || 4), 0, 200),
    secret: env.LADDER_SECRET || "",
    appeal: env.LADDER_APPEAL || "https://github.com/triumviwar/triumviwar.github.io/issues (title: Ranked ban appeal)",
    extra: (env.LADDER_SERVER_ARGS || "").split(" ").filter(Boolean),     // (tests: fogaudit, maxsecs:...)
    maps: (env.LADDER_MAPS || "random_1v1").split(",").map((s) => s.trim()).filter(Boolean),
    trustProxy: env.LADDER_TRUST_PROXY === "1",
    logFormat: env.LADDER_LOG_FORMAT === "json" ? "json" : "text",
    logLevel: ["debug", "info", "warn", "error"].includes(env.LADDER_LOG_LEVEL) ? env.LADDER_LOG_LEVEL : "info",
    backupHour: num("LADDER_BACKUP_HOUR", env.LADDER_BACKUP_HOUR ?? 4, -1, 23),        // -1: no automatic backup
    backupKeep: num("LADDER_BACKUP_KEEP", env.LADDER_BACKUP_KEEP ?? 14, 1, 1000),
    replayDays: num("LADDER_REPLAY_DAYS", env.LADDER_REPLAY_DAYS ?? 90, 0, 3650),     // 0: kept for ever
    grace: num("LADDER_GRACE", env.LADDER_GRACE ?? 60, 0, 600),
    drainSecs: num("LADDER_DRAIN_SECS", env.LADDER_DRAIN_SECS ?? 1800, 0, 86400),
    noSteamOk: env.LADDER_ALLOW_NO_STEAM === "1",
    steam: { key: env.STEAM_PUBLISHER_KEY || "", appid: env.STEAM_APP_ID || "", identity: env.STEAM_IDENTITY || "triumviwar-ladder" },
    version: env.LADDER_GAME_VERSION || "",
    // rate limits: [tokens, per seconds]
    limits: { any: [40, 10], login: [10, 60], report: [10, 3600], appeal: [5, 86400] },
  };
  c.regions = parseRegions(env.LADDER_REGIONS || "eu", relayPublic, publicUrl);
  return c;
}

// The reasons not to start (a list of plain sentences); empty: fine.
export function problems(c) {
  const out = [];
  if (c.secret.length < 16) out.push("LADDER_SECRET must be set (32 or more random characters; make one with: openssl rand -hex 32)");
  else if (!c.dev && c.secret.length < 32) out.push("LADDER_SECRET is too short for a real server: use 32 or more random characters (openssl rand -hex 32)");
  const steamOn = c.steam.key !== "" && c.steam.appid !== "";
  if (!c.dev && !steamOn && !c.noSteamOk) out.push("STEAM_PUBLISHER_KEY and STEAM_APP_ID are not set: nobody could sign in (set them, or LADDER_DEV=1 on a test server)");
  if (c.steam.appid && !/^\d{3,10}$/.test(c.steam.appid)) out.push("STEAM_APP_ID must be the game's number (e.g. 3456780)");
  if (c.dev && steamOn && !c.noSteamOk) out.push("the DEV sign-in is on while the Steam key is set: this looks like a public server. Remove LADDER_DEV / --dev");
  return out;
}

const mask = (s) => (s ? s.slice(0, 3) + "..." + ` (${s.length} chars)` : "(not set)");
export function summary(c) {
  return { port: c.port, data: c.data, db: c.db, dev: c.dev, steam: c.steam.key ? `app ${c.steam.appid}, key ${mask(c.steam.key)}` : "off",
    secret: mask(c.secret), relay: c.relay, relayPublic: c.relayPublic, regions: c.regions.map((r) => r.id).join(","),
    maxMatches: c.maxMatches, godot: c.godot, project: c.project, maps: c.maps.join(","), trustProxy: c.trustProxy,
    backups: c.backupHour < 0 ? "off" : `daily at ${c.backupHour}:00 UTC, keep ${c.backupKeep}`, grace: c.grace };
}
