#!/bin/bash
# THE COMPUTERS' PROBE (ai-perf-all, docs/ai_perf_all.md): a measuring copy of the Crown's, the Clockwork's and the shared
# computer's scripts. Puts a timing wrapper round their functions (tools/ai_probe/wrap.py) and scripts/ai_probe.gd
# (AiProbe) in the working tree; a match run with `aiprobe` then prints every computer tick over 8 ms with its parts
# ("AITHINK") and, at the end, every part's numbers ("AIPROBE"; perf_bench calls AiProbe.report()).
#   tools/ai_probe/probe.sh          (then)  godot --headless --fixed-fps 60 --script res://tools/perf_bench.gd -- \
#       border_march crown clockwork hard strat:optimal strat0:optimal minutes:12 seed:1 aiprobe spike:50
#   tools/ai_probe/probe.sh undo     takes it all out again (the files as they were)
#   python3 tools/ai_probe/stats.py DIR   the tables
# Never commit the tree with the probe in.
set -e
cd "$(dirname "$0")/../.."
P=tools/ai_probe
FILES=$(ls scripts/ai.gd scripts/ai_*.gd scripts/crown_sites.gd scripts/expansion_spots.gd | grep -v -E 'ai_brood|ai_bench_human|ai_story|ai_probe|ai_wr1000')
if [ "$1" = "undo" ]; then
	python3 $P/wrap.py --undo $FILES scripts/gear_econ.gd scripts/clock_sites.gd scripts/game.gd scripts/gear.gd
	rm -f scripts/ai_probe.gd scripts/ai_probe.gd.uid
	exit 0
fi
cp $P/ai_probe.gd.txt scripts/ai_probe.gd
python3 - <<'PY'
p = 'scripts/ai.gd'
s = open(p).read()
for a, b in [('func _physics_process(delta: float) -> void:\n\tvar _p0 := Time.get_ticks_usec()\n',
		'func _physics_process(delta: float) -> void:\n\tvar _p0 := Time.get_ticks_usec()\n\tAiProbe.begin() #aiprobe\n'),
		('\tProf.add("ai", _p0)\n', '\tProf.add("ai", _p0)\n\tAiProbe.tick(game, self, _p0) #aiprobe\n'),
		('func _think_stage(i: int) -> void:\n', 'func _think_stage(i: int) -> void:\n\tAiProbe.stage = i #aiprobe\n')]:
	assert a in s, a
	s = s.replace(a, b, 1)
open(p, 'w').write(s)
p = 'scripts/ai_crown.gd'
s = open(p).read()
a = 'func _think_stage(i: int) -> void:\n'
assert a in s
s = s.replace(a, a + '\tAiProbe.stage = i #aiprobe\n', 1)
open(p, 'w').write(s)
PY
python3 $P/wrap.py $P/skip.txt $FILES
# AIPROBE_MORE=1: also the searches the computers call in other scripts (gear rings, Clocktower sites, the placing rules)
if [ -n "$AIPROBE_MORE" ]; then
	python3 $P/wrap.py $P/skip.txt scripts/gear_econ.gd scripts/clock_sites.gd
	python3 $P/wrap.py --only ${AIPROBE_ONLY:-placement_problem,center_of_team,units_near,find_path,ring_spot,candidate,spring_for,find_spot,halls_of,econ_by_hall,supply_used,has_working,can_train,unit_price,producers,army,labourers,workers,army_value,worker_count} scripts/game.gd scripts/gear.gd
fi
echo "probe in: run a match with aiprobe; tools/ai_probe/probe.sh undo when done"
