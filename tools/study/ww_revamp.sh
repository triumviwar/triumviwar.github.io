#!/bin/bash
# THE WORLD WAR REVAMP's measure (docs/world_war_revamp.md): W wars (default 24, seeds 1000+) in each of four setups:
# three sides and the three two-side pairings, two at a time. Extra arguments go to every run (tune=..., rv=3).
#   tools/study/ww_revamp.sh [out file] [args...]
OUT="${1:-/dev/stdout}"; shift; W="${WARS:-24}"; G="${GODOT:-godot}"
cd "$(dirname "$0")/../.."
run() { $G --headless --path . --script res://tools/sim_world_war_tune.gd -- wars=$W "$@" 2>&1 | grep SUMMARY; }
{
run sides=crown,clockwork,brood "$@" &
run sides=crown,clockwork "$@" &
wait
run sides=crown,brood "$@" &
run sides=clockwork,brood "$@" &
wait
} >> "$OUT"
