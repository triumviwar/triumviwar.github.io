# The ranked ladder, ready for the release (job ranked-ladder, 2026-12-02)

The owner, 2026-12-02: ranked online will be in the first release; "the ladder will need to be built. I already made a
Steam dev account, I am waiting the confirmation period."

This page says what was built to take the ranked prototype of 0.34.0 (`docs/online_ranked.md`, which still explains
how ranked works and why) to release quality, everything that could be done before Steam gives the game its App ID.
It is written to be read aloud: it assumes no server experience. The last part is the list of what you do once Steam
confirms the account.

## In short

- **Players**: if your connection drops in a ranked match, the game gets you back into it by itself, and the match
  waits for you (paused) for up to a minute. If you close the game, the RANKED page offers REJOIN THE MATCH. Whoever
  does not come back in time loses the match (a forfeit). The RANKED page also picks your region by its ping, shows
  the SEASONS with your record in each, MY MATCHES, and has REPORT A PLAYER (also on the battle report).
- **The server**: the ladder service now reads its settings from one file, checks a Steam sign-in with Steam itself,
  refuses anyone asking too fast, checks everything sent to it, upgrades its own database safely, backs it up every
  day, keeps a clean log, answers health checks, finishes the matches in play before it stops, and comes as a Docker
  setup with step-by-step instructions to put it on Oracle's free server.
- **Tests**: the whole thing runs end to end on one computer (`tools/test_ranked.sh`): two players, the ladder, the
  match host and the relay; a dropped player comes back, another leaves for good and forfeits. All passed.
- **Waiting for Steam**: the App ID, the publisher key, GodotSteam in the Steam build, the server's web address. The
  checklist is at the end.

## What a player sees

**FIND A MATCH** as before: pick a faction and press the button. New on the RANKED page:

- **Region**: AUTO (the default) times each region the server offers and queues you in the nearest; the buttons show
  each region's time in milliseconds. You may pick one yourself. "After 30 s, also meet players from other regions"
  (on by default) widens the search when your region is quiet. With one server there is one region; the buttons
  appear when there are more.
- **REJOIN THE MATCH**: shown when your ranked match is still being played (you closed the game, or your connection
  was gone too long for the game to notice). FIND A MATCH is off until that match is over.
- **SEASONS**: every season, newest first, with when it started and ends, your rating, matches, wins and losses and
  your place, and a button to its leaderboard.
- **LEADERBOARD**: by faction as before, now for any season (‹ OLDER / NEWER ›), your own row in gold.
- **MY MATCHES**: your last 20 ranked matches (won / lost, opponent, rating change, "forfeit" when someone left), each
  with REPORT.
- **REPORT A PLAYER**: on MY MATCHES and on the battle report after a ranked match. Pick a reason (CHEATING, ABUSE IN
  CHAT, DID NOT PLAY, SMURF ACCOUNT, OTHER), add a few words if you like, SEND. One report per match; a match up to 7
  days old. Nothing happens automatically: a person looks at it with the match's replay.

**In a match**: when the other player's connection drops, the match pauses and the banner says "Purple lost the
connection: waiting 52 s for them to come back." Nobody can resume it meanwhile. When your own connection drops, your
screen says "Connection lost: getting back into the match (70 s)..." and the game reconnects by itself; the match goes
on with a 3-2-1 once your game has loaded again. Leaving on purpose (MENU > QUIT TO MENU) is giving up at once (a
surrender), so the other player does not sit through the wait.

## Reconnect: how it works

1. The match host (on our server) hears from the relay that a player's connection closed. It does not hand that side to
   a computer (that is what friendly online does): it **pauses the match** and starts a clock, `LADDER_GRACE` seconds
   (60 by default).
2. On the player's machine, `RankedRejoin` (scripts/net/ranked_rejoin.gd) sees the connection close. It asks the ladder
   `GET /rejoin` every 3 s; the ladder answers with a **fresh signed seat ticket** for the same match and seat, as long as
   that match is still being played.
3. The game joins the match host's room again with that ticket. The host checks it exactly like the first time (the
   ladder's signature, this match, this player, this seat), gives the player their side back and sends them the match
   as it stands: a brand-new picture of everything their side can see (`NetSession.rejoin`), so the fog rules hold
   exactly as before.
4. When the player's game has loaded it says so; the host lifts the pause and both screens count 3-2-1.
5. Nobody back when the clock runs out: the match counts as that player's **forfeit** (a loss; the rating moves as for any
   loss). If both drop, whoever dropped first runs out first.

A connection that dies without closing (a phone that lost its signal, a cable pulled) shows as no word from the host;
after 12 s of silence while the match is not paused, the game closes the dead connection itself and starts the same
rejoin. It gives up after 75 s (the server would have counted the forfeit by then) and says so.

What a rejoining player does not get back: their "last seen" memory of enemy buildings under the fog (the fresh picture
only holds what they see now), and the chat lines from before.

## The ladder service

Files in `tools/ladder/`:

| File | What |
|---|---|
| `ladder.mjs` | the service: HTTP, the queue, starting match hosts, housekeeping |
| `config.mjs` | every setting, read from the environment (or a settings file), checked at start |
| `guard.mjs` | the log, the rate limits, the checks on what players send |
| `store.mjs` | the database (SQLite) and its numbered upgrades ("migrations") |
| `steam.mjs` | the Steam Web API calls (sign-in, ownership, Steam's game bans) |
| `tickets.mjs`, `glicko2.mjs` | signed seats, ratings (unchanged) |
| `admin.mjs` | the admin tool (bans, reports, seasons, backups) |
| `test_ladder.mjs`, `test_ladder_http.mjs`, `fake_match_host.mjs` | its tests |
| `deploy/` | Dockerfile, docker-compose.yml, Caddyfile, ladder.env.example, update.sh |

### Settings

All in one file on the server, `tools/ladder/deploy/ladder.env` (copy `ladder.env.example`; every line is explained
there). The important ones:

| Setting | What |
|---|---|
| `LADDER_SECRET` | 64 random characters (`openssl rand -hex 32`), shared with the match hosts: it signs seats and results. The ladder refuses to start with fewer than 32. |
| `STEAM_APP_ID`, `STEAM_PUBLISHER_KEY` | the game's App ID and the publisher Web API key. Without them the ladder refuses to start (nobody could sign in), unless it is a test server. |
| `LADDER_DOMAIN`, `RELAY_DOMAIN`, `CERT_EMAIL` | the two web addresses of the machine and an e-mail for the certificates (Caddy uses these) |
| `LADDER_PUBLIC_URL`, `LADDER_RELAY_PUBLIC` | the same addresses as the players reach them (https:// and wss://) |
| `LADDER_MAX_MATCHES` | matches at once (about 3 a processor core: 6 on Oracle's free machine) |
| `LADDER_REGIONS` | `eu` (one region a server; several regions: see "Growing") |
| `LADDER_GRACE` | seconds a dropped player has to come back (60) |
| `LADDER_MAPS`, `LADDER_APPEAL` | the ranked map pool; where a banned player appeals |
| `LADDER_BACKUP_HOUR`, `LADDER_BACKUP_KEEP` | the daily backup (4:00 UTC, the newest 14 kept) |
| `LADDER_REPLAY_DAYS` | replays deleted after 90 days, as the privacy policy says (a banned player's are kept) |
| `LADDER_LOG_FORMAT`, `LADDER_LOG_LEVEL` | `text` or `json`; `info` or `debug` |
| `LADDER_DEV` | the DEV sign-in (anyone may claim any account): tests only. The ladder **refuses to start** with it while a Steam key is set, so it cannot be left on by mistake on the real server. |

### Safety

- **Sign-in**: the game asks Steam for a ticket made for our ladder (`getAuthTicketForWebApi("triumviwar-ladder")`) and
  sends it; the ladder asks Steam whose it is (`ISteamUserAuth/AuthenticateUserTicket`, with the publisher key) and
  whether that account owns the game (`ISteamUser/CheckAppOwnership`). The game never says its own account number. The
  game lets the ticket go once the ladder has read it (`cancelAuthTicket`). This code was in the prototype; it is tested
  against answers in Steam's documented shapes, never against real Steam (no App ID yet).
- **Rate limits**: 40 requests in 10 s from one address; 10 sign-ins a minute from one address; 10 reports an hour and
  5 appeals a day per player. Over the limit: "Too many requests" (HTTP 429) with how long to wait. Behind Caddy the
  address is the player's own (`LADDER_TRUST_PROXY=1`, set in docker-compose).
- **Checks on everything sent**: bodies of 16 KB at most, JSON objects only, factions / regions / report reasons from
  fixed lists, names cleaned to letters, digits and `_ . -` (24 at most), free text cleaned and cut (appeals 2,000
  characters, reports 500), account numbers and match ids checked by their shape. A bad request gets a plain answer
  (400) instead of an error.
- **The match hosts' own pages** (`/internal/...`: the room is open, the result, a rejoin) need the shared secret's
  signature, and Caddy does not let them be reached from outside at all.
- **The shared secret** goes to each match host in its environment, no longer on its command line (where any user of
  the machine could have read it in the process list).
- **Sessions** last 7 days; old ones are cleaned every hour; a ban ends a player's sessions at once.

### The database

One SQLite file, `/data/ladder.db` in the Docker volume (`tools/ladder/data/ladder.db` without Docker).

- **Upgrades (migrations)**: the database remembers its version. A new ladder runs the newer upgrades in order when it
  starts, each all-or-nothing, and first writes a copy of the old file next to it (`ladder.db.before-v2.bak`). An old
  ladder refuses a database newer than itself (so a rollback cannot damage it). Upgrade 2 (this job) added the players'
  reports, a season's planned end, the rejoin count of each match, and the indexes the leaderboard and history read.
  A database from the 0.34.0 prototype upgrades in place (tested).
- **Backups**: every day at `LADDER_BACKUP_HOUR` (UTC) a complete, consistent copy goes to `/data/backups/`
  (`ladder-20261202-0400.db`), made while the ladder runs (SQLite's `VACUUM INTO`); the newest 14 are kept. By hand:
  `admin.mjs backup`. These copies are on the same machine: copy one off it now and then ("Backups off the machine").
- **Check**: `admin.mjs check` runs SQLite's own check and prints the counts.

### Health checks and the log

- `GET /health`: the service answers and its database reads (version, how long it has run, matches in play, players in
  the queue). Docker checks it every 30 s and the deploy guide shows you how to look at it.
- `GET /ready`: it can also make matches (Godot answers, the database checks out). 503 with the reason otherwise.
- `GET /ping`: an empty answer (the region timing).
- The log: one line per event (`2026-12-02T10:00:00Z INFO  login sid=7656... provider=steam`), or JSON lines with
  `LADDER_LOG_FORMAT=json`. Sign-ins, matches, results, reports, refusals, every failed request; the frequent polling
  only with `LADDER_LOG_LEVEL=debug`. Secrets and tickets are never written. Docker keeps the last 100 MB.

### Stopping and updating

A stop (`docker compose down`, an update, a reboot) no longer cuts matches short: the ladder stops making new matches
(the queue says "The ranked server is restarting for an update: try again in a few minutes."), waits for the matches in
play to finish (30 minutes at most), then closes. A second stop signal closes at once.

### New pages of the service

| Path | What |
|---|---|
| `GET /rejoin` | your match still in play: a fresh seat ticket, the room and the relay; else `{"state": "none"}` |
| `POST /report` | `{match, reason, text}`: report the other player of one of your matches |
| `GET /seasons` | every season with your record in it |
| `GET /leaderboard?season=N&faction=...` | any season's leaderboard (rows carry `you: true` for your own) |
| `GET /regions` | the regions and the address to time for each |
| `GET /ready`, `GET /ping` | readiness, timing |
| `POST /internal/rejoined` | a match host: a player came back (counted on the match) |
| `GET /me` | now also `live` (your match still in play) and `season_ends` |

### The admin tool

On the server: `docker compose exec ladder node tools/ladder/admin.mjs <command>` (without Docker: `node
tools/ladder/admin.mjs --env-file tools/ladder/deploy/ladder.env <command>`).

| Command | What |
|---|---|
| `player <steamid64>` | everything about a player: rating, matches with replays, reports by the match hosts and by players, bans |
| `reports` / `seen <id>` | the match hosts' cheat reports (flagged first) / mark one looked at |
| `player-reports` / `player-seen <id>` | what players reported about each other / mark one looked at |
| `ban <steamid64> --reason "..." [--days N] [--evidence m_...] [--steam]` | ban (from ranked; `--steam` also asks Steam's game ban) |
| `unban <steamid64> --reason "..."` / `bans` / `appeals` | as before |
| `season new "Season 2" [--ends 2027-03-01]` / `season ends 2027-03-01` | start a season / set when the current one ends (shown in the game) |
| `backup [file]` / `check` | a backup now / the database's check |

## Putting it on a server (Oracle Cloud Always Free, step by step)

What you need: an e-mail address and a payment card (Oracle checks it; the Always Free machine costs nothing), and about
an hour. Oracle's free ARM machine (Ampere A1) has, since August 2026, 2 processor cores and 12 GB of memory: enough for
about 6 matches at once with everything on the one machine.

**1. The account.** Go to oracle.com/cloud/free and sign up. Pick a "home region" near your players (it cannot be
changed later; for Europe e.g. Frankfurt or Amsterdam). Free ARM machines are sometimes "out of capacity" in busy
regions: if creating one fails in step 2, try again later or another availability domain.

**2. The machine.** In the Oracle console: Menu > Compute > Instances > Create instance.
- Name: `triumviwar-ranked`.
- Image: Canonical Ubuntu 24.04. Shape: change shape > Ampere > VM.Standard.A1.Flex, 2 OCPUs, 12 GB memory.
- Networking: keep "create new virtual cloud network" and "assign a public IPv4 address".
- SSH keys: "Generate a key pair for me" and **download both keys** (you cannot get them again).
- Boot volume: the default (about 47 GB) is enough.
- Create. When it is "Running", write down its **public IP address**.

**3. Open the doors (ports 80 and 443).** Two places, both needed:
- In the console: the instance > its subnet > the security list > Add ingress rules: source `0.0.0.0/0`, TCP,
  destination port `80`; and another for `443`.
- On the machine itself (Oracle's Ubuntu has its own firewall rules), after you log in in step 5:
  ```
  sudo iptables -I INPUT 6 -m state --state NEW -p tcp --dport 80 -j ACCEPT
  sudo iptables -I INPUT 6 -m state --state NEW -p tcp --dport 443 -j ACCEPT
  sudo netfilter-persistent save
  ```

**4. Two web addresses.** The players' games need names, not an IP address, for the secure connections. Either buy a
domain (a few euros a year at any registrar) and add two "A records", `ladder` and `relay`, both pointing at the IP
address; or, free, make two names at duckdns.org (e.g. `triumviwar-ladder.duckdns.org` and
`triumviwar-relay.duckdns.org`) pointing at the IP. Wait until `ping ladder.yourdomain` answers with your IP.

**5. Log in to the machine.** From your PC (Windows: PowerShell):
```
ssh -i path\to\the-private-key.key ubuntu@<the IP address>
```
Everything below is typed there.

**6. Install Docker and get the game.**
```
curl -fsSL https://get.docker.com | sudo sh
sudo usermod -aG docker ubuntu
exit
```
Log in again (step 5), then:
```
git clone --depth 1 --branch <the release tag, e.g. v0.39.0> https://github.com/triumviwar/triumviwar.github.io.git
cd triumviwar.github.io/tools/ladder/deploy
cp ladder.env.example ladder.env
nano ladder.env
```
In nano fill in: the two domains (`LADDER_DOMAIN`, `RELAY_DOMAIN`, and the same with https:// and wss:// in
`LADDER_PUBLIC_URL` and `LADDER_RELAY_PUBLIC`), your e-mail (`CERT_EMAIL`), `LADDER_SECRET` (type `openssl rand -hex 32`
in another window and paste what it prints), and, once Steam has confirmed, `STEAM_APP_ID` and `STEAM_PUBLISHER_KEY`.
Save with Ctrl+O, Enter, then Ctrl+X. (Before Steam confirms you can try everything with `LADDER_DEV=1` and no Steam
lines; take it out again before players come.)

**7. Start it.**
```
docker compose up -d --build
```
The first time takes 10 to 20 minutes (it downloads Godot and prepares the game). Then:
```
docker compose ps                      (three services, "running"; the ladder "healthy" after a minute)
curl https://ladder.yourdomain/health  (an answer with "ok": true)
docker compose logs --tail 50 ladder   (the ladder's last lines)
```

**8. The game.** Put the address in the release build: `Settings.LADDER_DEFAULT` in `scripts/settings.gd`
(`"https://ladder.yourdomain"`). Until then a test build can type it on the RANKED page (LADDER ADDRESS).

**Updating** to a new game version (the ranked server must run the same version as the players: the queue refuses
others with "update the game"):
```
cd ~/triumviwar.github.io && sh tools/ladder/deploy/update.sh v0.39.1
```
It backs up the database, fetches that version, rebuilds, and restarts; the matches in play finish first.

**Backups off the machine.** The daily backups live on the server. Now and then (weekly is good) copy the newest to your
PC, from your PC:
```
ssh -i the-key ubuntu@<IP> "cd triumviwar.github.io/tools/ladder/deploy && docker compose exec -T ladder sh -c 'ls -t /data/backups | head -1'"
ssh -i the-key ubuntu@<IP> "cd triumviwar.github.io/tools/ladder/deploy && docker compose exec -T ladder sh -c 'cat /data/backups/<that name>'" > ladder-backup.db
```

**Restoring a backup** (a damaged database, a mistake):
```
cd ~/triumviwar.github.io/tools/ladder/deploy
docker compose stop ladder
docker compose run --rm --entrypoint sh ladder -c "cp /data/backups/<the backup>.db /data/ladder.db && rm -f /data/ladder.db-wal /data/ladder.db-shm"
docker compose up -d ladder
```

**Things to know about the free machine**: Oracle may take back an Always Free machine that sits nearly idle for a week
(processor under 20%); a ladder with players is not idle, but an empty one before the release may be. Upgrading the
account to "Pay As You Go" (still free for the Always Free resources) stops that. Keep a backup off the machine.

**Without Docker** (if you prefer): Node 22.5 or newer and Godot 4.7 (Linux, headless) on the machine, the game cloned,
`godot --headless --import` once in its folder, then `node tools/ladder/ladder.mjs --env-file tools/ladder/deploy/ladder.env`
as a systemd service, the relay `node tools/relay/local_relay.mjs 8799`, and Caddy in front with the same Caddyfile
(with `ladder:8790` / `relay:8799` replaced by `127.0.0.1:...`).

## Once Steam confirms: the checklist

In Steamworks (partner.steamgames.com):
1. **Pay the app fee** and create the app: you get the **App ID** (a number).
2. **The publisher Web API key**: Users & Permissions > Manage Groups > your group (or a new one with only you) > Create
   Web API key. It is a secret: it goes only in `ladder.env` on the server (`STEAM_PUBLISHER_KEY`), with `STEAM_APP_ID`.
   Never in the game, never in git.
3. **Depots**: SteamPipe > Depots: one for Windows and one for Linux if you ship it (Mac later); set the launch options
   (the game's executable) under Installation > General. Builds are uploaded with SteamCMD (`app_build` scripts); the web
   and Android builds stay outside Steam.

In the game (the Steam build only):
4. **GodotSteam**: download the GodotSteam GDExtension release for Godot 4.7 (godotsteam.com, MIT licence) and unzip its
   `addons/godotsteam/` into the project for the Steam export only; keep it out of the web and Android exports (the export
   presets' exclude filter). It brings Valve's Steamworks libraries: ship them only in the Steam build.
5. **The App ID**: put it in `Identity.APP_ID` (`scripts/net/identity.gd`), and while testing outside Steam a file
   `steam_appid.txt` holding the number next to the game's executable. Steam starts by itself (`Identity.boot`, called at
   the game's start; it does nothing in a build without GodotSteam) and RANKED appears on the ONLINE page.
6. **The ladder's address** in `Settings.LADDER_DEFAULT` (`scripts/settings.gd`), so players never type it (the LADDER
   ADDRESS box then hides).

On the server:
7. Fill `STEAM_APP_ID` and `STEAM_PUBLISHER_KEY` in `ladder.env`, remove `LADDER_DEV`, `docker compose up -d`. The ladder
   refuses to start with the DEV sign-in next to a Steam key, and without either.
8. **The domain and certificates**: the two names point at the server (step 4 above); Caddy gets the certificates itself
   the first time it starts (it needs ports 80 and 443 open). Check `https://ladder.yourdomain/health` in a browser.

The first real test:
9. Two Steam accounts that own the game (Steamworks can give you keys), two computers (or one plus a friend's): both
   sign in on RANKED, both FIND A MATCH, play, check the result and the leaderboard. Pull one network cable mid-match to
   see the rejoin. Replace the test answers in `tools/ladder/fixtures/` with real ones if any field differs.
10. Before the first real Steam game ban: check the parameters of `ICheatReportingService` on its Steamworks page (the
    prototype's code is written from the documentation, `docs/online_ranked.md` "Bans and appeals").
11. The **privacy policy** (the draft in `docs/online_ranked.md`, filled in with your name and contact) on the store page
    and the website, with the ban policy and the appeal address (`LADDER_APPEAL`).
12. At the release: `DevTools.STILL_VIEWER` false (CLAUDE.md), and tag the release so the server can be updated to the
    same version (`update.sh <tag>`).

## Tests

- `node tools/ladder/test_ladder.mjs` (no network, a second): ratings, Steam with recorded answers, tickets, the store,
  and now the upgrades (a prototype database upgraded with its data, a copy made, run once, a newer one refused), the
  backup is a working database, players' reports (one a match, only your own matches), seasons, the rate limit, the
  checks on names, text, ids and choices, the forwarded address only behind our proxy, the body checks, the settings
  (regions, a short secret, no Steam, DEV next to a Steam key, a bad number, the settings file). 52 checks.
- `node tools/ladder/test_ladder_http.mjs` (about 20 s, no Godot: `fake_match_host.mjs` stands in for the match host):
  the service over real HTTP: health, readiness, regions, refusals of bad sign-ins (bad JSON, unknown provider, a huge
  body, not an account number), the queue's refusals, a match made, the queue refused while in it, `live` on `/me`,
  REJOIN's fresh ticket (and none for others, none after the end), the secret not on the match host's command line,
  the result, the rejoin counted, reports, seasons, the leaderboard, an unsigned result refused, a stop that refuses new
  matches and waits for the one in play, the sign-in rate limit, and a public server's settings refused. 39 checks.
- `tools/test_ranked.sh` (about 5 minutes; Godot and Node): both tests above, the tickets across the two languages, then
  the real thing on one computer: relay, ladder, the match hosts it starts and four headless players.
  Match 1: Alice cheats (refused, stripped, flood dropped, all logged and flagged) and wins; **Bruno's connection drops
  at 35 s, the match waits (Alice sees the banner), he is back in about 1.5 s** and surrenders at 80 s; ratings move,
  replay stored, no fog leak (2,688 pictures checked, 0 leaks). Match 2: **Dora leaves for good at 25 s; after the
  grace time the match is her forfeit**, Edda's win, both results marked forfeit. Bans refused at sign-in and queue.
- `tools/test_online.sh` and `tools/test_online.sh coop` (friendly online, unchanged behaviour: a player who leaves is
  still replaced by a computer there).

Last run (this branch, 0.38.311 + this job, this cloud machine): `test_ranked.sh` RANKED ALL OK (Bruno back 1.4 s after
his drop; Dora's forfeit 40 s after she left, the test's grace); `test_ladder.mjs` 52 OK; `test_ladder_http.mjs` 39 OK;
`tools/test_ranked_menu.gd` (the RANKED page's screens with made-up answers: home with REJOIN and AUTO region, searching,
found, an old season's leaderboard, SEASONS, MY MATCHES, the report box, the result panel, a forfeit's text) RANKED MENU
ALL OK; `test_online.sh` HOST and GUEST ALL OK; `test_online.sh coop` all OK but `guest_ground_attack_hits_body`, which
fails the same way on main (docs/online_ranked.md); `test_online.sh spectators` and `tournament` ALL OK;
`test_net_fog.gd`, `test_online_fix.gd`, `test_ladder_ticket.gd`, `test_i18n.gd` pass. The game starts with no script
error (with and without the DEV switch). (Godot 4.7 aborts as it quits after any headless run on this machine, on main
too: not from this job.)

## What is not done, honestly

- **The Docker image was not built here**: this cloud machine has no Docker engine. The compose file was checked
  (`docker compose config` reads it), both Godot downloads the Dockerfile uses exist (x86 and ARM), and the steps inside
  it (Godot headless, the game's import, the ladder with these settings, the relay) were run here without Docker on x86.
  The first `docker compose up --build` on the server is the image's first build; if it fails, its message says which
  step, and "Without Docker" below is the fallback.
- **Steam was never called for real** (no App ID yet): sign-in, ownership and game bans are tested against answers in
  the documented shapes only.
- **GodotSteam is not in the repository** (it is the Steam build's): `Identity.boot` and the ticket's release are
  written against its documented functions and guarded so that a build without it runs as before.
- **The relay on the server is `local_relay.mjs`**, the simple Node relay (it was written for tests and is the same
  protocol as the Cloudflare one). It is enough for one machine; the Cloudflare Worker relay remains an option
  (`LADDER_RELAY_PUBLIC` pointing at it), at the cost of one hop more for the match hosts.
- **One machine**: regions beyond one need a second server (see "Growing").
- **Region ping** is the time of a small web request (with its connection): a little more than the game's ping. It is
  meant for comparing regions with each other.
- **A rejoining player** loses their fog memory of buildings seen before and earlier chat lines (above).

## Growing (later)

- **More matches**: raise `LADDER_MAX_MATCHES` on a bigger machine (about 3 a core, 0.8 GB each).
- **A second region**: a second server with its own ladder, relay and database would be a second ladder (separate
  ratings). One ladder for several regions needs match hosts started on other machines (a small "runner" per machine
  that the ladder asks to start a match): not built. Until then `LADDER_REGIONS` lists only what one server serves.
- **Automatic off-machine backups**: rclone to Oracle Object Storage (free up to 20 GB) or any cloud drive, from cron.

## Claude's choices (for the owner to confirm)

1. **Grace 60 s, paused.** A dropped player's match waits paused rather than running on with their side standing still
   or a computer playing it (a computer playing your ranked match was felt unfair either way). Either player's pauses
   are untouched; nobody can resume during the wait. `LADDER_GRACE` changes the time; 0 = the prototype's rule (leave =
   lose at once).
2. **Both drop**: whoever dropped first runs out first and loses (no "aborted, nobody's fault" rule: it could be abused
   by pulling one's own cable when losing... which this rule punishes instead).
3. **A forfeit moves the ratings like any loss**, and MY MATCHES marks it "forfeit".
4. **REPORT A PLAYER**: five reasons, one report per match, matches up to 7 days old, 10 an hour; looked at by a person,
   never acted on automatically.
5. **Seasons have an optional end date** (`season ends ...`), shown in the game; starting the next season is still the
   admin's command (no automatic rollover, so a season never ends by accident).
6. **AUTO region by ping** and "meet other regions after 30 s" on by default (a small population at launch).
7. **The ladder refuses to start** in the two dangerous setups (no Steam and no DEV: nobody could sign in; DEV next to
   a Steam key: a public server open to anybody's made-up account) instead of only warning.
8. **The secret moved from the match host's command line to its environment** (`MATCH_SECRET`); `secret:` on the
   command line still works by hand.
9. **The LADDER ADDRESS box hides** in a build that carries its own address (`Settings.LADDER_DEFAULT`), except with
   the DEV switch.
10. **Quitting a ranked match on purpose surrenders at once** (Main._to_menu) rather than counting as a dropped
    connection that the opponent waits a minute for.
11. **Caddy** for https/wss (automatic certificates, three lines of settings) rather than nginx + certbot.
