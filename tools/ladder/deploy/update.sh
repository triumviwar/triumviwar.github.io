#!/bin/sh
# Update the ranked server to a new game version (docs/ranked_ladder.md, "Updating"):
#   sh tools/ladder/deploy/update.sh v0.39.0        (a release tag; without one: the newest main)
# The matches in play finish first (the old ladder waits for them, up to 30 minutes), then the new one starts.
# A backup of the database is taken before anything changes.
set -e
cd "$(dirname "$0")"
echo "== backup before the update"
docker compose exec -T ladder node tools/ladder/admin.mjs backup || echo "(no running ladder to back up: fine on the first start)"
echo "== the new code"
cd ../../..
git fetch --tags origin
if [ -n "$1" ]; then git checkout --quiet "$1"; else git checkout --quiet main && git pull --quiet --ff-only; fi
git log -1 --format='now at %h %s'
cd tools/ladder/deploy
echo "== build (a few minutes) and restart"
docker compose build
docker compose up -d
echo "== waiting for it to answer"
for i in $(seq 1 60); do
	if docker compose exec -T ladder node -e "fetch('http://127.0.0.1:8790/ready').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))" 2>/dev/null; then
		echo "ranked server ready"; docker compose exec -T ladder node -e "fetch('http://127.0.0.1:8790/health').then(r=>r.json()).then(j=>console.log(j))"; exit 0
	fi
	sleep 10
done
echo "it did not come up: look at  docker compose logs --tail 100 ladder"; exit 1
