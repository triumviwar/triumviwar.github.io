#!/bin/bash
# THE MIX IN PLAY (job audio-study, docs/audio_study.md): every scenario of the study recorded with the movie writer
# (the game's real sound output), then measured by tools/audio/mix_analyse.py.
#   tools/audio/mix_play.sh <outdir> [scenario ...]        (GODOT=path/to/godot; needs xvfb-run and ffmpeg)
# Writes <outdir>/<scenario>.json (the analysis), <scenario>.png (loudness over time by kind of sound) and keeps the
# sound as <scenario>.flac (the movie's pictures are thrown away). Extra game switches for every run: MIXARGS="...".
set -u
OUT=${1:?outdir}; shift
mkdir -p "$OUT"
G=${GODOT:-godot}
cd "$(dirname "$0")/../.."
declare -A S
S[skirmish]="pair a:crown b:brood n:16 secs:60 sound clicks alerts"
S[big_battle]="pair a:crown b:clockwork n:100 secs:60 sound clicks alerts"
S[brood_swarm]="pair a:brood b:crown n:100 secs:60 sound clicks alerts"
S[clock_spam]="pair a:clockwork b:clockwork n:100 secs:60 sound clicks alerts"
S[band]="muskets n:60 secs:60 sound band clicks"
S[dialogue]="pair a:crown b:brood n:60 secs:60 sound dialogue"
S[menu]="menu secs:60"
ORDER=(skirmish big_battle brood_swarm clock_spam band dialogue menu)
[ $# -gt 0 ] && ORDER=("$@")
for s in "${ORDER[@]}"; do
	echo "== $s"
	timeout 3600 xvfb-run -a "$G" --path . --rendering-driver opengl3 --resolution 320x180 --write-movie "$OUT/$s.avi" \
		--script res://tools/audio/mix_play.gd -- ${S[$s]} ${MIXARGS:-} soundtrace:"$OUT/$s.trace.json" 2>&1 | grep -E "^MIXPLAY|SCRIPT ERROR" | head -20
	ffmpeg -v quiet -y -i "$OUT/$s.avi" -vn -acodec pcm_f32le "$OUT/$s.wav" && rm -f "$OUT/$s.avi"
	python3 tools/audio/mix_analyse.py "$s" "$OUT/$s.wav" "$OUT/$s.trace.json" --json "$OUT/$s.json" --png "$OUT/$s.png" > /dev/null
	ffmpeg -v quiet -y -i "$OUT/$s.wav" -c:a flac "$OUT/$s.flac" && rm -f "$OUT/$s.wav"
done
