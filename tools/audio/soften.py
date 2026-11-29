"""SOFTENING THE HARSHEST SOUNDS (job audio-study, docs/audio_study.md).

The study measured every game sound for stridency (tools/audio/audio_study.py): the share of its energy in 2-5 kHz,
where the ear is most sensitive, plus the rasp of that band, its hard edge and how loud it is played. The sounds below
scored highest among those heard all game long. The generators (make_brood_sounds.py, make_clockwork_sounds.py, make_sfx2.py) pass
each sound through apply() as they write it: a gentle dip in the presence band and a little less top, nothing else
(no compressor, no change of pitch, length or timing). The unsoftened file is written beside it under
assets/audio_orig/ (the Settings switch AUDIO MIX: OLD plays those), so the old sound stays one click away.

    python3 tools/audio/make_brood_sounds.py voice/hatchlings     (remakes those, softened)
    SOFTEN=0 python3 tools/audio/make_brood_sounds.py ...         (the old, unsoftened sound)
"""
import os
import numpy as np
from scipy import signal

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ON = os.environ.get("SOFTEN", "1") != "0"

## name prefix -> presence dip in dB (at 3.2 kHz). The top shelf (above 7 kHz) is half of it.
SOFTEN = {
	# the Brood: raspy high calls pitched up, the wet growth sounds
	"voice/hatchlings/": -5.0, "voice/skywing/": -4.0, "voice/spitter/attack": -4.0,
	"brood/cocoon_split": -5.0, "brood/moult": -4.0, "brood/uproot": -5.0, "brood/hatch": -3.0,
	"combat/spitter_attack": -4.0, "combat/hatchlings_death": -3.0,
	# the Clockwork: the bright clangs (most of the ring at 6-9 kHz) and the ticks
	"voice/ticking_owl/": -5.0, "voice/clock_soldier/move": -3.0, "voice/cuckoo/move": -3.0,
	"select/escapement": -5.0, "select/movement_works": -4.0,
	"combat/pendulum_attack": -4.0, "combat/ticking_owl_attack": -4.0, "combat/springer_land": -4.0,
	"combat/winder_attack": -4.0, "combat/ballista_hit": -4.0, "combat/clock_soldier_attack": -3.0,
	"work/cog_press_stamp": -3.0,
	# the older synthesised sounds (make_sfx2.py): the Brood's research chime, the Clockwork's building pick, the
	# control-group tick (pressed all game long by a quick player)
	"brood/research": -4.0, "clock/select_building": -4.0, "ui/group_set": -3.0,
}


def amount(name):
	best = 0.0
	for k, v in SOFTEN.items():
		if name.startswith(k) and v < best:
			best = v
	return best


def _peak(f0, db, q, sr):
	a = 10 ** (db / 40)
	w = 2 * np.pi * f0 / sr
	al = np.sin(w) / (2 * q)
	b = [1 + al * a, -2 * np.cos(w), 1 - al * a]
	aa = [1 + al / a, -2 * np.cos(w), 1 - al / a]
	return np.array(b) / aa[0], np.array(aa) / aa[0]


def _shelf(f0, db, sr):
	a = 10 ** (db / 40)
	w = 2 * np.pi * f0 / sr
	al = np.sin(w) / 2 * np.sqrt(2)
	c = np.cos(w)
	b = [a * ((a + 1) + (a - 1) * c + 2 * np.sqrt(a) * al), -2 * a * ((a - 1) + (a + 1) * c),
		 a * ((a + 1) + (a - 1) * c - 2 * np.sqrt(a) * al)]
	aa = [(a + 1) - (a - 1) * c + 2 * np.sqrt(a) * al, 2 * ((a - 1) - (a + 1) * c), (a + 1) - (a - 1) * c - 2 * np.sqrt(a) * al]
	return np.array(b) / aa[0], np.array(aa) / aa[0]


def soften(x, sr, db):
	"""The presence dip (3.2 kHz, wide) and the top shelf, run forward and back (no phase smear on the hits)."""
	y = np.asarray(x, dtype=np.float64)
	b, a = _peak(3200.0, db, 0.7, sr)
	y = signal.filtfilt(b, a, y, axis=0)
	b, a = _shelf(7000.0, db / 2.0, sr)
	y = signal.filtfilt(b, a, y, axis=0)
	return y


TRIM = -1.0      # dB: the softened sound sits this much under the old one's loudest moment (they stood above the rest)


def loudest(x, sr):
	"""The loudest 400 ms, K-weighted (as the ear hears a short sound), in LUFS."""
	import pyloudnorm as pyln
	m = pyln.Meter(sr)
	y = np.asarray(x, dtype=np.float64)
	if y.ndim == 1:
		y = y[:, None]
	if len(y) < int(0.45 * sr):
		y = np.vstack([y, np.zeros((int(0.45 * sr) - len(y), y.shape[1]))])
	for f in m._filters.values():
		y = signal.lfilter(f.b, f.a, y, axis=0)
	p = (y ** 2).sum(axis=1)
	w = int(0.4 * sr)
	c = np.concatenate([[0.0], np.cumsum(p)])
	e = (c[w::int(0.05 * sr)] - c[:len(c) - w:int(0.05 * sr)][:len(c[w::int(0.05 * sr)])]) / w
	return -0.691 + 10 * np.log10(e.max() + 1e-12)


def apply(name, x, sr, save_orig=None):
	"""The sound as the game gets it: softened, then brought back to its old loudness (less TRIM), so it is less sharp,
	not merely quieter; its peak kept under -1 dBFS. With save_orig(path, x), the unsoftened one is kept under
	assets/audio_orig/."""
	db = amount(name)
	if db == 0.0 or not ON:
		return x
	if save_orig is not None:
		save_orig(orig_path(name), x)
	y = soften(x, sr, db)
	y = y * 10 ** ((loudest(x, sr) - loudest(y, sr) + TRIM) / 20)
	pk = float(np.abs(y).max())
	if pk > 10 ** (-1.0 / 20):
		y = y * (10 ** (-1.0 / 20) / pk)
	return y


def orig_path(name):
	rel = ("" if name.startswith("voice/") else "audio/") + name
	return os.path.join(ROOT, "assets", "audio_orig", rel + ".wav")
