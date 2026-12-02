# The ranked ladder service

Sign-in (Steam / a test server's DEV sign-in), the 1v1 queue with regions, Glicko-2 ratings, seasons, match records,
rejoining a match after a dropped connection, players' reports, bans and the match hosts' reports, in one Node program
(no packages) with one SQLite file. Running it, its settings and the server guide: `docs/ranked_ladder.md`. How ranked
works and why it is built this way: `docs/online_ranked.md`.

    LADDER_SECRET=<long random> node tools/ladder/ladder.mjs [--dev] --relay ws://127.0.0.1:8799 --godot godot
    node tools/ladder/admin.mjs ban|unban|bans|reports|seen|player|player-reports|appeals|season|backup|check ...
    node tools/ladder/test_ladder.mjs          # its own tests (no network)
    node tools/ladder/test_ladder_http.mjs     # over HTTP with a stand-in match host (no Godot)
    tools/test_ranked.sh                       # the whole thing end to end on one computer
    cd tools/ladder/deploy && docker compose up -d --build     # on a server (fill ladder.env first)

Files: `ladder.mjs` (HTTP + queue + starting match hosts + housekeeping), `config.mjs` (settings from the environment),
`guard.mjs` (log, rate limits, input checks), `store.mjs` (SQLite + migrations), `glicko2.mjs`, `steam.mjs` (Steam Web
API, server side only), `tickets.mjs` (the signed seats, same format as `scripts/net/ladder_ticket.gd`), `admin.mjs`,
`fixtures/` (Steam answers for the tests), `fake_match_host.mjs` (a stand-in for Godot in the HTTP test), `deploy/`
(Dockerfile, docker-compose.yml, Caddyfile, ladder.env.example, update.sh). The data (database, backups, results,
replays) goes to `tools/ladder/data/` (Docker: the volume at /data) unless LADDER_DATA says otherwise; keep it out of git.
