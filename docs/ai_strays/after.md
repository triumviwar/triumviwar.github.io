# AI strays: after (the territory map and the unit manager on, the same 36 games, 2026-12-03)

Made by `python3 tools/study/ai_strays.py report on` and `... pair` (docs/ai_strays.md).

## Arm on: 72 side-games

Unit-seconds of strays a side-game (the mean), by kind and by the side's faction v its foe:

| side | n | idle_open | lone_far | ignored | intruder | waiting | idle_worker |
|---|---|---|---|---|---|---|---|
| brood v brood | 12 | 0 | 14 | 15 | 63 | 3 | 462 |
| brood v clockwork | 6 | 0 | 47 | 10 | 4 | 0 | 467 |
| brood v crown | 6 | 10 | 25 | 0 | 0 | 0 | 1310 |
| clockwork v brood | 6 | 19 | 14 | 20 | 52 | 0 | 1525 |
| clockwork v clockwork | 12 | 6 | 73 | 2 | 4 | 0 | 2308 |
| clockwork v crown | 6 | 6 | 21 | 10 | 22 | 0 | 2075 |
| crown v brood | 6 | 16 | 206 | 45 | 224 | 19 | 34 |
| crown v clockwork | 6 | 0 | 186 | 26 | 0 | 0 | 37 |
| crown v crown | 12 | 75 | 274 | 9 | 39 | 0 | 1386 |
| ALL | 72 | 18 | 102 | 13 | 43 | 2 | 1147 |

Orphan strays (no part's purpose: idle_open off a post, lone_far off a far errand, ignored, intruder), the mean a side-game: brood v brood 78; brood v clockwork 14; brood v crown 10; clockwork v brood 82; clockwork v clockwork 12; clockwork v crown 38; crown v brood 277; crown v clockwork 26; crown v crown 106; ALL 70

Which computer part gave the stray its last order (unit-seconds, all games):

- idle_open: army/screen 608, army/wave 277, unit 101, cw/push 78, units/answer 62, scout 50, cw/raid 37, horses 22
- lone_far: crown_hold 3177, cw/push 856, army/wave 515, raid 514, brood/wave 465, army/finish 376, army/harass 365, tick_micro 303
- ignored: army/wave 258, brood/defend 120, none 120, crown/siege 118, tick_micro 83, units/answer 55, army/defend 47, units/home 37
- intruder: brood/wave 1403, brood/finish 947, army/wave 231, army/finish 158, army/screen 80, unit 64, raid 43, cw/army 42
- waiting: none 148
- idle_worker: unit 33642, none 23642, workers 12117, brood/alarm 8899, cw/army 1933, brood/grubs_vs_riders 1045, scout_deny 472, scout 277

Unit kinds most often stray:

- idle_open: cuirassier 630, musketeer 362, cuckoo 149, raptor 59, clock_soldier 46, ballista 32
- lone_far: cuirassier 4482, musketeer 682, clock_soldier 557, cannon 366, springer 231, raptor 226
- ignored: musketeer 228, cannon 140, cuckoo 137, hatchlings 79, dismounted 71, mortar 62
- intruder: raptor 2119, musketeer 391, tyrant_challenger 190, cuirassier 188, spitter 105, clock_soldier 42
- waiting: army 148
- idle_worker: winder 22905, grub 8845, labourer 7526

Outcomes (W won, w led at the bell, = even, l trailed, L lost):

- brood v brood: WLwlWLWLWLWL
- brood v clockwork: WLWWWL
- brood v crown: LWwWWW
- clockwork v brood: LWLLLW
- clockwork v clockwork: LWlwWLWLLWLW
- clockwork v crown: L=LwlL
- crown v brood: WLlLLL
- crown v clockwork: W=WlwW
- crown v crown: lwWLwllwwlWL

## Paired with the baseline

36 games, 72 side-games paired

| kind | base mean | on mean | change | sides better / worse |
|---|---|---|---|---|
| idle_open | 14 | 18 | +24% | 7 / 14 |
| lone_far | 104 | 102 | -2% | 25 / 29 |
| ignored | 20 | 13 | -32% | 24 / 20 |
| intruder | 39 | 43 | +11% | 13 / 16 |
| waiting | 0 | 2 | +335% | 1 / 2 |
| idle_worker | 815 | 1147 | +41% | 19 / 40 |
| ORPHANS (no part's purpose) | 72 | 70 | -2% | 26 / 28 |

(orphans paired t -0.1)
- orphans brood v brood: 119 -> 78
- orphans brood v clockwork: 15 -> 14
- orphans brood v crown: 4 -> 10
- orphans clockwork v brood: 24 -> 82
- orphans clockwork v clockwork: 10 -> 12
- orphans clockwork v crown: 138 -> 38
- orphans crown v brood: 222 -> 277
- orphans crown v clockwork: 32 -> 26
- orphans crown v crown: 83 -> 106

Outcomes per side, paired: g = ln(own score / foe score); d = on - base

| side | n | base g | on g | mean d | t | better / worse |
|---|---|---|---|---|---|---|
| ALL (non-mirror) | 36 | +0.00 | +0.00 | +0.00 | 0.0 | 15 / 15 |
| brood v brood | 12 | -0.00 | -0.00 | +0.00 | 0.0 | 6 / 6 |
| brood v clockwork | 6 | +0.39 | +0.45 | +0.06 | 0.1 | 3 / 2 |
| brood v crown | 6 | +1.67 | +1.28 | -0.39 | -0.5 | 3 / 2 |
| clockwork v brood | 6 | -0.39 | -0.45 | -0.06 | -0.1 | 2 / 3 |
| clockwork v clockwork | 12 | +0.00 | +0.00 | -0.00 | -0.0 | 5 / 5 |
| clockwork v crown | 6 | -1.23 | -1.08 | +0.15 | 0.3 | 3 / 2 |
| crown v brood | 6 | -1.67 | -1.28 | +0.39 | 0.5 | 2 / 3 |
| crown v clockwork | 6 | +1.23 | +1.08 | -0.15 | -0.3 | 2 / 3 |
| crown v crown | 12 | +0.00 | +0.00 | +0.00 | 0.0 | 5 / 5 |

base results: brood v brood LWWLWLLWWLwl; brood v clockwork WWlWlL; brood v crown WWwwWW; clockwork v brood LLwLwW; clockwork v clockwork LWWLWLLWWLLW; clockwork v crown LlLwLl; crown v brood LLllLL; crown v clockwork WwWlWw; crown v crown WLWLWLLWlwWL

on results: brood v brood WLwlWLWLWLWL; brood v clockwork WLWWWL; brood v crown LWwWWW; clockwork v brood LWLLLW; clockwork v clockwork LWlwWLWLLWLW; clockwork v crown L=LwlL; crown v brood WLlLLL; crown v clockwork W=WlwW; crown v crown lwWLwllwwlWL

## The longest examples

### idle_open
```
crcr_r0_1_dune_sea_A crown 8:45 134s cuirassier at [57, 34], last order by army/screen (0s before) 
crcr_r0_1_dune_sea_A crown 6:38 53s cuirassier at [79, 41], last order by army/screen (0s before) 
brcw_r0_3_ashford_crossing_B clockwork 13:50 50s cuckoo at [90, 89], last order by scout (0s before) 
crcr_r0_0_greenhold_A crown 13:10 49s musketeer at [59, 60], last order by army/wave (1s before) 
crcr_r0_0_greenhold_A crown 13:16 47s musketeer at [64, 64], last order by army/wave (7s before) 
crcr_r0_1_dune_sea_A crown 8:57 46s cuirassier at [58, 23], last order by army/screen (1s before) 
crcr_r0_2_frostfang_A crown 17:20 45s cuirassier at [62, 8], last order by army/screen (0s before) 
crbr_r0_0_greenhold_A crown 11:47 44s cuirassier at [28, 41], last order by army/screen (0s before) 
crcr_r0_0_greenhold_A crown 16:42 42s musketeer at [81, 11], last order by unit (6s before) 
crcr_r0_4_hollowfen_A crown 14:31 39s musketeer at [76, 90], last order by army/wave (0s before) 
```

### lone_far
```
crcr_r0_4_hollowfen_A crown 16:44 114s cuirassier at [79, 42], last order by crown_hold (11s before) move
cwcw_r0_3_ashford_crossing_A clockwork 11:30 101s springer at [86, 92], last order by cw/push (41s before) amove
cwcw_r0_3_ashford_crossing_A clockwork 9:12 98s clock_soldier at [75, 83], last order by cw/push (21s before) amove
crcr_r0_4_hollowfen_A crown 16:12 95s cannon at [66, 61], last order by army/hunt (0s before) amove
crcr_r0_3_ashford_crossing_A crown 5:35 78s cuirassier at [51, 103], last order by crown_hold (4s before) move
crcr_r0_4_hollowfen_A crown 5:11 75s cuirassier at [53, 55], last order by crown_hold (9s before) move
crcr_r0_3_ashford_crossing_A crown 15:56 69s musketeer at [13, 62], last order by army/wave (2s before) amove
cwcw_r0_3_ashford_crossing_A clockwork 9:42 66s clock_soldier at [67, 95], last order by cw/push (1s before) amove
crbr_r0_0_greenhold_A crown 7:25 56s cuirassier at [57, 45], last order by crown_hold (13s before) move
crcw_r0_0_greenhold_A crown 14:14 56s cannon at [79, 65], last order by army/finish (5s before) amove
```

### ignored
```
brcw_r0_3_ashford_crossing_B clockwork 15:14 21s cuckoo at [19, 18], last order by - (-1s before) idle raptor
brbr_r0_5_cinder_steps_A brood 13:11 20s pterodactyl at [85, 60], last order by - (-1s before) idle raptor
crcr_r0_2_frostfang_A crown 9:53 16s cannon at [40, 25], last order by army/wave (14s before) idle cuirassier
crcw_r0_5_cinder_steps_B clockwork 14:23 16s cuckoo at [18, 40], last order by units/answer (8s before) idle dismounted
brbr_r0_2_frostfang_A brood 14:21 14s hatchlings at [97, 49], last order by brood/defend (2s before) idle raptor
crbr_r0_2_frostfang_A crown 13:23 14s mortar at [24, 28], last order by tick_micro (3s before) idle brute
crcw_r0_3_ashford_crossing_B clockwork 18:23 14s ballista at [39, 37], last order by cw/army (3s before) idle musketeer
brcw_r0_0_greenhold_A clockwork 13:37 13s cuckoo at [89, 64], last order by units/home (27s before) idle spitter
crbr_r0_0_greenhold_A crown 12:20 13s musketeer at [93, 55], last order by crown/siege (0s before) hold tyrannosaur dry
brbr_r0_2_frostfang_A brood 14:23 12s hatchlings at [98, 49], last order by brood/defend (0s before) hold raptor
```

### intruder
```
crcr_r0_4_hollowfen_A crown 14:13 74s musketeer at [75, 84], last order by army/wave (19s before) 60
crbr_r0_2_frostfang_A crown 18:56 65s raptor at [1, 56], last order by brood/wave (11s before) 350
crbr_r0_2_frostfang_A crown 18:56 65s raptor at [0, 56], last order by brood/wave (11s before) 350
crbr_r0_2_frostfang_A crown 18:56 65s raptor at [1, 56], last order by brood/wave (11s before) 350
crbr_r0_2_frostfang_A crown 18:56 65s raptor at [1, 56], last order by brood/wave (11s before) 350
crbr_r0_2_frostfang_A crown 18:56 63s raptor at [1, 56], last order by brood/wave (11s before) 350
crbr_r0_2_frostfang_A crown 18:56 63s raptor at [0, 56], last order by brood/wave (11s before) 350
crbr_r0_2_frostfang_A crown 18:56 63s raptor at [0, 56], last order by brood/wave (11s before) 350
crbr_r0_1_dune_sea_B crown 12:31 54s raptor at [94, 44], last order by brood/wave (51s before) 200
crcr_r0_0_greenhold_A crown 16:33 53s musketeer at [83, 4], last order by army/wave (26s before) 240
```
