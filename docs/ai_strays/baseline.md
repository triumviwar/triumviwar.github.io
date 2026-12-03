# AI strays: the baseline (main 0.38.345 + the order tag, 36 games, 2026-12-03)

Made by `python3 tools/study/ai_strays.py report base` (the study's method: docs/ai_strays.md).

## Arm base: 72 side-games

Unit-seconds of strays a side-game (the mean), by kind and by the side's faction v its foe:

| side | n | idle_open | lone_far | ignored | intruder | waiting | idle_worker |
|---|---|---|---|---|---|---|---|
| brood v brood | 12 | 0 | 11 | 15 | 104 | 0 | 490 |
| brood v clockwork | 6 | 0 | 46 | 11 | 0 | 0 | 446 |
| brood v crown | 6 | 0 | 50 | 0 | 0 | 0 | 258 |
| clockwork v brood | 6 | 0 | 9 | 21 | 4 | 0 | 1632 |
| clockwork v clockwork | 12 | 7 | 91 | 1 | 2 | 0 | 1740 |
| clockwork v crown | 6 | 56 | 3 | 31 | 50 | 0 | 1791 |
| crown v brood | 6 | 5 | 194 | 84 | 128 | 6 | 0 |
| crown v clockwork | 6 | 0 | 231 | 32 | 0 | 0 | 0 |
| crown v crown | 12 | 49 | 257 | 13 | 35 | 0 | 595 |
| ALL | 72 | 14 | 104 | 20 | 39 | 0 | 815 |

Which computer part gave the stray its last order (unit-seconds, all games):

- idle_open: army/screen 520, scout_deny 184, none 150, cw/push 85, army/wave 74, horses 20
- lone_far: crown_hold 2709, cw/push 1020, army/finish 1017, army/harass 637, brood/wave 547, army/wave 403, raid 380, tick_micro 308
- ignored: none 305, army/wave 226, crown/siege 219, army/defend 174, brood/defend 139, tick_micro 109, army/finish 49, scout_deny 48
- intruder: brood/wave 1998, army/wave 178, army/finish 159, crown_hold 155, unit 133, tick_micro 91, cw/push 26, raid 25
- waiting: none 34
- idle_worker: unit 21630, none 16971, brood/alarm 8293, workers 8244, cw/army 2253, scout_deny 607, brood/grubs_vs_riders 337, scout 221

Unit kinds most often stray:

- idle_open: cuirassier 520, cuckoo 334, netter 85, cannon 74, musketeer 20
- lone_far: cuirassier 4312, musketeer 868, clock_soldier 513, raptor 348, springer 321, cannon 305
- ignored: cannon 305, musketeer 290, cuckoo 260, dismounted 124, hatchlings 117, mortar 71
- intruder: raptor 1831, musketeer 296, cuirassier 269, spitter 210, dismounted 154, springer 26
- waiting: army 34
- idle_worker: winder 22336, grub 6892, labourer 2996

Outcomes (W won, w led at the bell, = even, l trailed, L lost):

- brood v brood: LWWLWLLWWLwl
- brood v clockwork: WWlWlL
- brood v crown: WWwwWW
- clockwork v brood: LLwLwW
- clockwork v clockwork: LWWLWLLWWLLW
- clockwork v crown: LlLwLl
- crown v brood: LLllLL
- crown v clockwork: WwWlWw
- crown v crown: WLWLWLLWlwWL

## The longest examples

### idle_open
```
crcr_r0_0_greenhold_A crown 17:14 144s cuirassier at [40, 59], last order by army/screen (0s before) 
crcr_r0_0_greenhold_A crown 17:17 113s cuirassier at [61, 50], last order by army/screen (0s before) 
crcr_r0_0_greenhold_A crown 17:19 92s cuirassier at [58, 47], last order by army/screen (0s before) 
crcw_r0_4_hollowfen_A clockwork 16:26 92s cuckoo at [86, 92], last order by - (-1s before) 
crcw_r0_4_hollowfen_A clockwork 16:26 92s cuckoo at [84, 90], last order by scout_deny (196s before) 
crcw_r0_4_hollowfen_A clockwork 16:26 92s cuckoo at [85, 91], last order by scout_deny (196s before) 
crcw_r0_2_frostfang_A clockwork 16:50 58s cuckoo at [103, 45], last order by - (-1s before) 
crcr_r0_1_dune_sea_A crown 11:59 52s cuirassier at [43, 52], last order by army/screen (0s before) 
crcr_r0_4_hollowfen_A crown 9:50 32s cannon at [31, 44], last order by army/wave (7s before) 
cwcw_r0_0_greenhold_A clockwork 12:47 32s netter at [10, 55], last order by cw/push (54s before) 
```

### lone_far
```
cwcw_r0_1_dune_sea_A clockwork 11:30 108s ballista at [78, 16], last order by cw/push (1s before) amove
cwcw_r0_4_hollowfen_A clockwork 13:16 106s clock_soldier at [119, 68], last order by cw/push (38s before) amove
crcr_r0_0_greenhold_A crown 16:46 99s cannon at [75, 67], last order by army/finish (0s before) amove
crcr_r0_0_greenhold_A crown 16:46 97s cannon at [76, 68], last order by army/finish (0s before) amove
crcr_r0_0_greenhold_A crown 5:02 96s cuirassier at [63, 10], last order by crown_hold (7s before) move
crbr_r0_3_ashford_crossing_B crown 5:46 92s cuirassier at [97, 42], last order by crown_hold (4s before) move
crbr_r0_0_greenhold_A brood 15:11 88s raptor at [5, 59], last order by brood/wave (89s before) amove
crcr_r0_0_greenhold_A crown 10:19 81s musketeer at [73, 69], last order by army/wave (6s before) amove
crcr_r0_0_greenhold_A crown 15:09 80s cuirassier at [55, 25], last order by crown_hold (4s before) move
crbr_r0_3_ashford_crossing_B crown 13:48 79s cuirassier at [51, 103], last order by crown_hold (4s before) move
```

### ignored
```
brcw_r0_3_ashford_crossing_B clockwork 13:50 37s cuckoo at [18, 20], last order by - (-1s before) 
brcw_r0_3_ashford_crossing_B clockwork 13:50 36s cuckoo at [18, 20], last order by - (-1s before) 
crcw_r0_4_hollowfen_A clockwork 15:51 32s cuckoo at [85, 91], last order by scout_deny (161s before) 
crcw_r0_4_hollowfen_A clockwork 15:52 32s cuckoo at [86, 92], last order by - (-1s before) 
crbr_r0_3_ashford_crossing_B crown 18:25 25s mortar at [104, 98], last order by tick_micro (4s before) 
brcw_r0_2_frostfang_A brood 13:41 20s tyrannosaur at [16, 18], last order by - (-1s before) 
crcr_r0_0_greenhold_A crown 16:19 19s cannon at [75, 67], last order by army/finish (43s before) 
crbr_r0_1_dune_sea_B crown 13:20 17s musketeer at [98, 59], last order by army/defend (34s before) 
brcw_r0_5_cinder_steps_B brood 12:00 16s dilophosaurus at [87, 69], last order by - (-1s before) 
crcw_r0_4_hollowfen_A clockwork 15:51 16s cuckoo at [84, 90], last order by scout_deny (161s before) 
```

### intruder
```
crcw_r0_3_ashford_crossing_B clockwork 16:17 86s cuirassier at [54, 25], last order by crown_hold (23s before) 60
crbr_r0_3_ashford_crossing_B crown 14:29 76s raptor at [101, 68], last order by brood/wave (4s before) 375
brbr_r0_1_dune_sea_A brood 11:17 72s raptor at [86, 31], last order by brood/wave (27s before) 310
brbr_r0_1_dune_sea_A brood 11:17 72s raptor at [86, 31], last order by brood/wave (48s before) 310
crbr_r0_3_ashford_crossing_B crown 14:33 72s raptor at [107, 66], last order by brood/wave (8s before) 325
crbr_r0_3_ashford_crossing_B crown 14:33 72s raptor at [109, 66], last order by brood/wave (8s before) 350
brbr_r0_1_dune_sea_A brood 11:17 69s raptor at [85, 31], last order by brood/wave (27s before) 310
brbr_r0_1_dune_sea_A brood 11:17 69s raptor at [86, 31], last order by brood/wave (27s before) 310
brbr_r0_1_dune_sea_A brood 11:17 69s raptor at [86, 31], last order by brood/wave (11s before) 310
crbr_r0_3_ashford_crossing_B crown 14:36 69s raptor at [107, 53], last order by brood/wave (11s before) 150
```

### idle_worker
```
crcr_r0_4_hollowfen_A crown 14:32 124s labourer at [92, 83], last order by unit (0s before) 
crcr_r0_4_hollowfen_A crown 14:13 117s labourer at [116, 83], last order by - (-1s before) 
crcr_r0_4_hollowfen_A crown 14:13 117s labourer at [99, 89], last order by - (-1s before) 
crcr_r0_4_hollowfen_A crown 14:32 109s labourer at [95, 90], last order by unit (0s before) 
crcr_r0_4_hollowfen_A crown 10:45 108s labourer at [2, 9], last order by unit (0s before) 
crcr_r0_4_hollowfen_A crown 10:49 104s labourer at [11, 5], last order by unit (4s before) 
crcr_r0_4_hollowfen_A crown 14:32 98s labourer at [90, 91], last order by unit (0s before) 
brcw_r0_5_cinder_steps_B clockwork 2:20 83s winder at [13, 10], last order by unit (0s before) 
brcw_r0_2_frostfang_A clockwork 3:57 81s winder at [103, 63], last order by workers (2s before) 
cwcw_r0_4_hollowfen_A clockwork 5:31 81s winder at [109, 92], last order by unit (0s before) 
```
