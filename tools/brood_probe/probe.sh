#!/bin/bash
# THE BROOD COMPUTER'S PROBE (brood-ai-perf, docs/brood_ai_perf.md): a measuring copy of the Brood computer's spot
# searches. Puts a timing wrapper round each search and the checks under it, and scripts/nb_probe.gd (NbProbe), in the
# working tree; a match run with `nbprobe` then prints every think of a Brood part over 8 ms with its parts ("NBTHINK"),
# `nbprobe:all` every think, and every spot a creature is sent to grow or root on ("NBDEC", to compare two versions).
#   tools/brood_probe/probe.sh            (then)  godot --headless --fixed-fps 60 --script res://tools/perf_bench.gd -- \
#       border_march crown brood hard strat:optimal strat0:optimal minutes:12 seed:1 nbprobe
#   tools/brood_probe/probe.sh undo       takes it all out again (the files as they were)
# Never commit the tree with the probe in.
set -e
cd "$(dirname "$0")/../.."
P=tools/brood_probe
FILES="scripts/ai_brood_new.gd scripts/brood_root.gd scripts/rootmaw_spots.gd scripts/expansion_spots.gd scripts/brood_layout.gd scripts/brood_new.gd"
if [ "$1" = "undo" ]; then
	python3 $P/unwrap.py $FILES
	rm -f scripts/nb_probe.gd scripts/nb_probe.gd.uid
	exit 0
fi
cp $P/nb_probe.gd.txt scripts/nb_probe.gd
python3 $P/wrap.py scripts/ai_brood_new.gd _nb_find_spot _nb_turtle_spot _nb_supply_turtle_spot _nb_father_spot _layout_ok _nb_far_spots _nb_fresh_turtle_spot _maw_need_room _nb_eco_sites _nb_marked_spot _nb_expand_spot _nb_maw_room _root_to _nb_short _nb_next_father _nb_father_due _maw_expand_due
python3 $P/wrap.py scripts/brood_root.gd morph_problem _place_problem
python3 $P/wrap.py scripts/rootmaw_spots.gd spots_cached candidates pick assign _fixed fit
python3 $P/wrap.py scripts/expansion_spots.gd nb_pick
python3 $P/wrap.py scripts/brood_layout.gd exact closes _cut_off _verdict _sync
python3 - <<'PY'
p = 'scripts/ai_brood_new.gd'
s = open(p).read()
for a, b in [('\tf.call()\n\tProf.add("ai/brood/" + part, t0)\n', '\tf.call()\n\tProf.add("ai/brood/" + part, t0)\n\tNbProbe.think(game, team, part, t0)\n'),
		('\t\tbest.give({"o": "nb_morph", "k": k, "p": spot})', '\t\tNbProbe.dec(game, team, "morph " + k, spot)\n\t\tbest.give({"o": "nb_morph", "k": k, "p": spot})'),
		('\tu.give({"o": "nb_root", "p": p})', '\tNbProbe.dec(game, team, "root " + u.kind, p)\n\tu.give({"o": "nb_root", "p": p})')]:
	assert a in s, a
	s = s.replace(a, b, 1)
open(p, 'w').write(s)
PY
echo "probe in: run a match with nbprobe (or nbprobe:all); tools/brood_probe/probe.sh undo when done"
