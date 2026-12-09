# How fast units knock down buildings (0.38.425)

The owner, 2026-12-09: compare the siege units with StarCraft II, "something in between" the old times and StarCraft's,
and ordinary soldiers faster against buildings too.

Measured with `tools/bench_building_kill.gd` (one unit alone against a Crown Town Hall, 1,600 hp, armour 2, nobody
repairing; ammunition and wind kept full; the clock runs from the attack order with the unit in reach, guns set up).
SC2's Command Center is 1,500 hp, armour 1; its times are worked out from the standard numbers at Faster speed.

What changed:
- `Defs.BUILDING_HIT` 1.6: every enemy unit's blow on a building x1.6 before armour (Entity.take_damage). The computers'
  wall-breaking sums (AI, Unit) count it too.
- building_bonus: Field Cannon 6.25 -> 3.9 (same time as before), Mortar 2.25 -> 3.4, Brute 2.5 -> 2.9 (Battering Horns
  3.5 -> 4.05; the Brute must still break a gate faster than its price in Raptors, test_brute_siege check), Tyrant Sire
  1.4 -> 1.45, Venom Sire 1.2 -> 1.5, Storm Sire 1 -> 1.25, Brood Mother 1.2 -> 1.7, Spring Ballista 2 -> 2.9,
  Pendulum 2 -> 1.6 (with x1.6 it still comes out faster than before).

| Unit | Before | Now | StarCraft II match |
|---|---|---|---|
| Field Cannon | 35 s | 35 s | Siege Tank (sieged) 47 s |
| Mortar | 146 s | 55 s | Siege Tank 47 s |
| Brute | 61 s | 32 s | Ultralisk 27 s |
| Tyrant Sire | 70 s | 39 s | Ultralisk 27 s |
| Venom Sire | 124 s | 65 s | Ultralisk 27 s |
| Storm Sire | 133 s | 61 s | Ultralisk 27 s / Brood Lord ~75 s |
| Brood Mother | 113 s | 47 s | Brutalisk (no multiplayer numbers; Thor 24 s) |
| Spring Ballista | 140 s | 55 s | Immortal 32 s |
| Pendulum | 104 s | 79 s | Colossus 89 s |
| Musketeer | ~6.5 min | 3.7 min | Marine ~3 min |
| Clock Soldier | ~6.5 min | 3.6 min | Marine / Zealot |
| Horseman | | 3.2 min | |
| Spitter | | 3.7 min | |
| Raptor | ~9.5 min | ~5 min | Zergling ~3 min |

(The first measurement told the owner a lone Raptor took a Town Hall in 1.5 min: wrong, the Brood Mother from the
trial before was still by the hall biting it. The bench now runs the Mother last.)

Tests after: test_brute_siege check, test_crown_siege, test_ai_brood, test_brood_casters, test_cw_dart,
test_pendulum_air, test_pendulum_v2 pass; test_ballista (online) and test_ballista_ai (escort crew) fail the same on
0.38.424.
