# The Serpent buff: tables

Made by tools/study/serpent_balance.py (report --n 30, labreport). Arms: A = today (serpent-balance's games, the old code); X = the buff + the coaching (v the Brood, the mirror); Y = the same with no Serpents v the Crown (the new default there); Xk = Serpents made v the Crown (5 games, dropped); A2 = today replayed on the new code with every switch off (2 games: they did not replay A). Arms B to E are serpent-balance's.

## Real games

### Clockwork v Crown

| arm | games | won | led | even | behind | lost | won or led | won or led, enemy | g | paired g v A (t) | better / worse (sign p) | length (min) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| A today (all off) | 30 | 1 | 3 | 8 | 8 | 10 | 4 | 18 | -0.71 |  |  | 18.7 |
| B serpfront + serpgrow (handling only) | 30 | 0 | 3 | 6 | 10 | 11 | 3 | 21 | -0.86 | -0.15 (-0.7) n 30 | 13 / 13 (1.00) | 18.8 |
| C TOUGH + serpfront + serpgrow | 30 | 0 | 1 | 1 | 12 | 16 | 1 | 28 | -1.24 | -0.53 (-2.2) n 30 | 8 / 16 (0.15) | 18.4 |
| D A LITTLE MORE BITE + serpfront + serpgrow | 30 | 0 | 0 | 5 | 15 | 10 | 0 | 25 | -0.88 | -0.16 (-0.6) n 30 | 13 / 12 (1.00) | 19.1 |
| E TOUGH + serpfront + serpgrow + serpfeed (the computer feeds them gears) | 30 | 1 | 2 | 4 | 9 | 14 | 3 | 23 | -1.00 | -0.29 (-1.1) n 30 | 9 / 19 (0.09) | 18.7 |
| A2 today replayed on the new code (serpbuff:off serpcoach:off) | 1 | 0 | 0 | 0 | 0 | 1 | 0 | 1 | -2.22 | -1.67 (0.0) n 1 | 0 / 1 (1.00) | 17.4 |
| Xk THE BUFF + the coaching + Serpents v the Crown (serpkeep on; 5 games, then dropped) | 5 | 0 | 0 | 0 | 3 | 2 | 0 | 5 | -0.98 | -1.36 (-2.5) n 5 | 1 / 4 (0.38) | 18.7 |
| Y THE BUFF + the coaching, no Serpents v the Crown | 30 | 1 | 2 | 3 | 13 | 11 | 3 | 24 | -0.87 | -0.15 (-0.6) n 30 | 11 / 17 (0.34) | 18.8 |

| arm | income 8 / 12 / 16 (ours) | income 8 / 12 / 16 (enemy) | army 8 / 12 / 16 (ours) | army 8 / 12 / 16 (enemy) | halls lost ours / enemy |
|---|---|---|---|---|---|
| A | 9,844 / 19,616 / 26,808 | 8,867 / 18,212 / 30,187 | 1,376 / 3,044 / 2,537 | 1,244 / 2,119 / 2,916 | 1.73 / 0.30 |
| B | 9,855 / 19,693 / 27,060 | 8,740 / 18,385 / 30,567 | 1,472 / 2,949 / 2,662 | 1,232 / 2,324 / 3,273 | 2.00 / 0.00 |
| C | 9,767 / 19,486 / 26,251 | 8,905 / 18,862 / 31,675 | 1,228 / 2,705 / 2,142 | 1,317 / 2,505 / 3,601 | 3.03 / 0.03 |
| D | 9,773 / 19,795 / 27,550 | 8,854 / 18,525 / 32,023 | 1,403 / 2,817 / 2,526 | 1,331 / 2,416 / 3,378 | 2.30 / 0.07 |
| E | 9,871 / 19,603 / 26,522 | 8,917 / 18,773 / 31,487 | 1,325 / 2,899 / 2,304 | 1,229 / 2,405 / 3,320 | 2.50 / 0.17 |
| A2 | 9,954 / 19,992 / 23,830 | 8,740 / 21,660 / 40,800 | 700 / 2,940 / 75 | 1,490 / 2,545 / 3,440 | 5.00 / 0.00 |
| Xk | 9,932 / 20,608 / 28,259 | 9,272 / 19,888 / 34,212 | 1,388 / 3,056 / 1,230 | 1,300 / 2,353 / 3,218 | 2.40 / 0.00 |
| Y | 9,772 / 19,614 / 26,543 | 8,727 / 18,491 / 32,213 | 1,320 / 2,736 / 2,559 | 1,247 / 2,112 / 3,367 | 2.20 / 0.23 |

| arm | Serpents built (a game) | fought | killed | damage a Serpent | damage per 100 cogs | biggest (gears) | in the push |
|---|---|---|---|---|---|---|---|
| A | 0.0 | 0 | 0 | 0 | 0 | 0 | 0% |
| B | 6.1 | 129 | 153 | 35 | 21 | 24 | 2% |
| C | 5.4 | 133 | 146 | 55 | 32 | 16 | 0% |
| D | 5.8 | 143 | 155 | 62 | 37 | 18 | 2% |
| E | 5.8 | 127 | 128 | 78 | 42 | 43 | 11% |
| A2 | 0.0 | 0 | 0 | 0 | 0 | 0 | 0% |
| Xk | 10.0 | 35 | 41 | 63 | 35 | 22 | 31% |
| Y | 0.0 | 0 | 0 | 0 | 0 | 0 | 0% |

### Clockwork v Brood

| arm | games | won | led | even | behind | lost | won or led | won or led, enemy | g | paired g v A (t) | better / worse (sign p) | length (min) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| A today (all off) | 30 | 6 | 6 | 1 | 5 | 12 | 12 | 17 | -0.42 |  |  | 17.2 |
| B serpfront + serpgrow (handling only) | 30 | 5 | 5 | 2 | 3 | 15 | 10 | 18 | -0.57 | -0.16 (-0.4) n 30 | 7 / 18 (0.04) | 17.0 |
| C TOUGH + serpfront + serpgrow | 30 | 5 | 5 | 1 | 9 | 10 | 10 | 19 | -0.44 | -0.02 (-0.1) n 30 | 15 / 12 (0.70) | 17.8 |
| D A LITTLE MORE BITE + serpfront + serpgrow | 30 | 6 | 2 | 2 | 10 | 10 | 8 | 20 | -0.38 | +0.03 (0.1) n 30 | 15 / 14 (1.00) | 17.6 |
| E TOUGH + serpfront + serpgrow + serpfeed (the computer feeds them gears) | 30 | 11 | 0 | 0 | 5 | 14 | 11 | 19 | -0.26 | +0.16 (0.5) n 30 | 12 / 13 (1.00) | 15.5 |
| A2 today replayed on the new code (serpbuff:off serpcoach:off) | 1 | 1 | 0 | 0 | 0 | 0 | 1 | 0 | +2.06 | +4.53 (0.0) n 1 | 1 / 0 (1.00) | 16.9 |
| X THE BUFF + the coaching (the new default) | 30 | 11 | 3 | 1 | 8 | 7 | 14 | 15 | +0.24 | +0.66 (1.9) n 30 | 20 / 8 (0.04) | 16.9 |

| arm | income 8 / 12 / 16 (ours) | income 8 / 12 / 16 (enemy) | army 8 / 12 / 16 (ours) | army 8 / 12 / 16 (enemy) | halls lost ours / enemy |
|---|---|---|---|---|---|
| A | 8,479 / 17,471 / 22,095 | 6,620 / 14,605 / 21,587 | 2,037 / 2,494 / 2,619 | 1,103 / 2,858 / 3,356 | 2.00 / 0.83 |
| B | 8,494 / 17,615 / 22,720 | 6,600 / 14,502 / 21,213 | 1,981 / 2,755 / 2,373 | 1,083 / 3,246 / 4,089 | 2.47 / 0.67 |
| C | 8,482 / 17,563 / 22,863 | 6,652 / 15,008 / 22,987 | 1,955 / 2,875 / 2,502 | 1,182 / 3,518 / 4,158 | 2.10 / 0.67 |
| D | 8,492 / 17,601 / 22,332 | 6,494 / 14,812 / 22,281 | 2,043 / 2,651 / 2,016 | 1,123 / 3,244 / 3,949 | 2.07 / 0.80 |
| E | 8,477 / 17,246 / 20,099 | 6,756 / 14,848 / 20,469 | 1,902 / 2,639 / 2,368 | 1,073 / 3,298 / 3,635 | 2.37 / 1.47 |
| A2 | 7,644 / 15,986 / 25,865 | 5,667 / 14,271 / 20,870 | 740 / 3,830 / 5,285 | 425 / 4,270 / 755 | 0.00 / 4.00 |
| X | 8,501 / 17,355 / 22,184 | 6,449 / 13,560 / 20,017 | 1,930 / 2,904 / 2,744 | 1,107 / 2,955 / 3,196 | 1.80 / 1.47 |

| arm | Serpents built (a game) | fought | killed | damage a Serpent | damage per 100 cogs | biggest (gears) | in the push |
|---|---|---|---|---|---|---|---|
| A | 1.9 | 47 | 46 | 66 | 35 | 13 | 0% |
| B | 1.7 | 41 | 42 | 63 | 32 | 12 | 1% |
| C | 1.8 | 47 | 45 | 111 | 53 | 14 | 3% |
| D | 1.7 | 43 | 43 | 79 | 41 | 12 | 2% |
| E | 1.6 | 43 | 37 | 153 | 67 | 16 | 15% |
| A2 | 2.0 | 1 | 1 | 6 | 4 | 6 | 0% |
| X | 2.4 | 66 | 60 | 223 | 102 | 16 | 35% |

### Clockwork mirror (our side switched)

| arm | games | won | led | even | behind | lost | won or led | won or led, enemy | g | paired g v A (t) | better / worse (sign p) | length (min) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| A today (all off) | 30 | 14 | 4 | 3 | 4 | 5 | 18 | 9 | +0.71 |  |  | 17.4 |
| B serpfront + serpgrow (handling only) | 30 | 12 | 2 | 2 | 1 | 13 | 14 | 14 | -0.06 | -0.77 (-1.5) n 30 | 14 / 11 (0.69) | 16.6 |
| C TOUGH + serpfront + serpgrow | 30 | 8 | 6 | 4 | 5 | 7 | 14 | 12 | +0.09 | -0.62 (-1.4) n 30 | 9 / 18 (0.12) | 18.0 |
| D A LITTLE MORE BITE + serpfront + serpgrow | 30 | 12 | 4 | 2 | 3 | 9 | 16 | 12 | +0.25 | -0.46 (-0.9) n 30 | 12 / 17 (0.46) | 17.4 |
| E TOUGH + serpfront + serpgrow + serpfeed (the computer feeds them gears) | 30 | 12 | 1 | 1 | 4 | 12 | 13 | 16 | -0.03 | -0.74 (-1.4) n 30 | 10 / 17 (0.25) | 16.6 |
| X THE BUFF + the coaching (the new default) | 30 | 16 | 1 | 3 | 1 | 9 | 17 | 10 | +0.53 | -0.18 (-0.3) n 30 | 10 / 15 (0.42) | 16.7 |

| arm | income 8 / 12 / 16 (ours) | income 8 / 12 / 16 (enemy) | army 8 / 12 / 16 (ours) | army 8 / 12 / 16 (enemy) | halls lost ours / enemy |
|---|---|---|---|---|---|
| A | 10,054 / 19,852 / 26,928 | 9,871 / 17,885 / 23,596 | 1,570 / 3,970 / 5,152 | 1,310 / 2,334 / 3,059 | 1.13 / 1.90 |
| B | 10,074 / 18,772 / 23,955 | 10,043 / 18,491 / 24,146 | 1,602 / 3,273 / 4,038 | 1,354 / 3,158 / 4,218 | 1.73 / 1.50 |
| C | 10,048 / 18,982 / 26,634 | 10,182 / 19,859 / 26,435 | 1,431 / 3,175 / 4,756 | 1,682 / 3,245 / 4,126 | 0.80 / 1.37 |
| D | 10,012 / 19,180 / 25,839 | 9,959 / 18,628 / 24,440 | 1,436 / 3,226 / 4,491 | 1,552 / 3,015 / 3,505 | 1.43 / 1.87 |
| E | 9,896 / 18,458 / 23,112 | 9,846 / 18,372 / 23,684 | 1,507 / 2,826 / 3,776 | 1,435 / 3,263 / 4,043 | 1.97 / 1.60 |
| X | 9,821 / 18,653 / 24,161 | 9,896 / 17,656 / 22,499 | 1,470 / 3,648 / 5,265 | 1,403 / 2,807 / 3,191 | 1.23 / 1.97 |

| arm | Serpents built (a game) | fought | killed | damage a Serpent | damage per 100 cogs | biggest (gears) | in the push |
|---|---|---|---|---|---|---|---|
| A | 4.1 | 79 | 71 | 62 | 37 | 26 | 0% |
| B | 3.8 | 83 | 76 | 102 | 59 | 26 | 10% |
| C | 4.6 | 106 | 89 | 128 | 72 | 23 | 7% |
| D | 4.6 | 115 | 97 | 135 | 78 | 25 | 7% |
| E | 4.3 | 113 | 93 | 207 | 107 | 21 | 25% |
| X | 4.6 | 123 | 93 | 398 | 230 | 25 | 68% |

(In arm A of the mirror nothing is switched: 'won or led' there is only the side and spot noise.)

### Clockwork v the Crown harass player

| arm | games | won | led | even | behind | lost | won or led | won or led, enemy | g | paired g v A (t) | better / worse (sign p) | length (min) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| A today (all off) | 10 | 9 | 1 | 0 | 0 | 0 | 10 | 0 | +2.33 |  |  | 14.7 |
| C TOUGH + serpfront + serpgrow | 10 | 9 | 1 | 0 | 0 | 0 | 10 | 0 | +2.50 | +0.17 (0.5) n 10 | 6 / 2 (0.29) | 14.3 |

| arm | income 8 / 12 / 16 (ours) | income 8 / 12 / 16 (enemy) | army 8 / 12 / 16 (ours) | army 8 / 12 / 16 (enemy) | halls lost ours / enemy |
|---|---|---|---|---|---|
| A | 8,939 / 18,586 / 23,024 | 7,144 / 11,048 / 12,974 | 1,714 / 4,637 / 6,110 | 508 / 691 / 412 | 0.00 / 2.30 |
| C | 9,101 / 18,849 / 22,838 | 6,878 / 10,364 / 11,352 | 1,786 / 4,686 / 6,352 | 503 / 376 / 211 | 0.00 / 1.90 |

| arm | Serpents built (a game) | fought | killed | damage a Serpent | damage per 100 cogs | biggest (gears) | in the push |
|---|---|---|---|---|---|---|---|
| A | 0.0 | 0 | 0 | 0 | 0 | 0 | 0% |
| C | 2.3 | 9 | 4 | 22 | 12 | 9 | 0% |

### Clockwork v the Brood harass player

| arm | games | won | led | even | behind | lost | won or led | won or led, enemy | g | paired g v A (t) | better / worse (sign p) | length (min) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| A today (all off) | 10 | 7 | 0 | 0 | 0 | 3 | 7 | 3 | +1.00 |  |  | 15.7 |
| C TOUGH + serpfront + serpgrow | 10 | 5 | 1 | 1 | 1 | 2 | 6 | 3 | +0.72 | -0.28 (-0.3) n 10 | 3 / 5 (0.73) | 16.8 |

| arm | income 8 / 12 / 16 (ours) | income 8 / 12 / 16 (enemy) | army 8 / 12 / 16 (ours) | army 8 / 12 / 16 (enemy) | halls lost ours / enemy |
|---|---|---|---|---|---|
| A | 7,933 / 16,045 / 21,392 | 6,768 / 14,082 / 17,964 | 1,939 / 3,422 / 4,765 | 1,349 / 2,608 / 2,006 | 1.10 / 2.60 |
| C | 8,027 / 16,731 / 21,793 | 6,869 / 14,244 / 20,565 | 1,892 / 3,088 / 3,962 | 1,237 / 2,552 / 2,037 | 1.30 / 1.80 |

| arm | Serpents built (a game) | fought | killed | damage a Serpent | damage per 100 cogs | biggest (gears) | in the push |
|---|---|---|---|---|---|---|---|
| A | 1.4 | 10 | 7 | 49 | 23 | 13 | 0% |
| C | 1.7 | 11 | 10 | 60 | 33 | 10 | 0% |

### Clockwork v the Clockwork harass player

| arm | games | won | led | even | behind | lost | won or led | won or led, enemy | g | paired g v A (t) | better / worse (sign p) | length (min) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| A today (all off) | 10 | 8 | 2 | 0 | 0 | 0 | 10 | 0 | +1.91 |  |  | 16.3 |
| C TOUGH + serpfront + serpgrow | 10 | 6 | 3 | 1 | 0 | 0 | 9 | 0 | +1.45 | -0.47 (-1.6) n 10 | 2 / 5 (0.45) | 17.5 |

| arm | income 8 / 12 / 16 (ours) | income 8 / 12 / 16 (enemy) | army 8 / 12 / 16 (ours) | army 8 / 12 / 16 (enemy) | halls lost ours / enemy |
|---|---|---|---|---|---|
| A | 10,680 / 21,325 / 28,066 | 10,310 / 18,376 / 20,551 | 1,896 / 6,758 / 7,962 | 1,460 / 1,389 / 456 | 0.00 / 3.50 |
| C | 10,259 / 20,329 / 29,292 | 9,950 / 18,659 / 23,429 | 1,761 / 4,684 / 6,863 | 1,617 / 1,648 / 1,562 | 0.00 / 2.90 |

| arm | Serpents built (a game) | fought | killed | damage a Serpent | damage per 100 cogs | biggest (gears) | in the push |
|---|---|---|---|---|---|---|---|
| A | 2.7 | 9 | 3 | 33 | 19 | 27 | 0% |
| C | 3.8 | 26 | 17 | 155 | 89 | 22 | 8% |



## The battle lab

| arm | what | fights | v Crown | v Brood | v Clockwork | all | early / mid / late | health counted | damage a Serpent |
|---|---|---|---|---|---|---|---|---|---|
| LA | A today: Clock Soldiers + new Serpents, the push as today | 120 | 9 | 7 | 16 | 11 | 10 / 12 / 10 | 18 | 33 |
| LB | B: Clock Soldiers + grown Serpents (16 small gears), pushed | 120 | 13 | 12 | 35 | 20 | 18 / 23 / 19 | 25 | 143 |
| LC | C: the same, TOUGH | 120 | 15 | 15 | 42 | 24 | 23 / 28 / 23 | 29 | 202 |
| LD | D: the same, A LITTLE MORE BITE | 120 | 15 | 15 | 39 | 24 | 20 / 28 / 23 | 27 | 182 |
| LBs | B: grown Serpents alone (85%, Winders 15%), pushed | 120 | 19 | 15 | 42 | 26 | 31 / 26 / 20 | 29 | 156 |
| LCs | C: grown Serpents alone, TOUGH | 120 | 34 | 26 | 69 | 43 | 49 / 45 / 37 | 45 | 242 |
| LDs | D: grown Serpents alone, A LITTLE MORE BITE | 120 | 25 | 19 | 63 | 36 | 42 / 38 / 29 | 38 | 196 |
| LCn | C without serpgrow: Clock Soldiers + NEW Serpents, pushed, TOUGH | 120 | 16 | 16 | 45 | 26 | 25 / 29 / 24 | 30 | 72 |
| LNs0 | today: NEW Serpents alone (6 small gears), pushed | 120 | 11 | 9 | 26 | 16 | 17 / 15 / 15 | 21 | 60 |
| LNs2 | TOUGH: new Serpents alone, pushed | 120 | 21 | 16 | 41 | 26 | 29 / 27 / 23 | 30 | 94 |
| LNs6 | BODY + BITE (6): new Serpents alone, pushed | 120 | 29 | 26 | 59 | 39 | 41 / 40 / 35 | 41 | 130 |
| LNs7 | BODY + GRIND without the bite (8): new Serpents alone, pushed | 120 | 19 | 21 | 49 | 30 | 30 / 31 / 30 | 34 | 93 |
| L6s | BODY + BITE (6): grown Serpents alone | 120 | 42 | 32 | 81 | 52 | 57 / 55 / 45 | 53 | 281 |
| L7s | BODY + BITE + GRIND (7): grown Serpents alone | 120 | 46 | 43 | 83 | 58 | 61 / 61 / 51 | 57 | 284 |
| LCn6 | BODY + BITE (6): Clock Soldiers + new Serpents, pushed | 120 | 22 | 19 | 45 | 29 | 29 / 31 / 27 | 33 | 104 |
| LCn7 | BODY + BITE + GRIND (7): Clock Soldiers + new Serpents, pushed | 120 | 21 | 20 | 46 | 29 | 28 / 33 / 27 | 34 | 102 |
| LK | for comparison: Clock Soldiers alone | 120 | 17 | 23 | 54 | 32 | 35 / 31 / 30 | 34 | 54 |
| LP | for comparison: Pendulums + Winders | 120 | 23 | 42 | 86 | 51 | 53 / 54 / 46 | 50 | 58 |

By enemy army (the Clockwork's share, the three sizes together):

| enemy | LA | LB | LC | LD | LBs | LCs | LDs | LCn | LNs0 | LNs2 | LNs6 | LNs7 | L6s | L7s | LCn6 | LCn7 | LK | LP |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| crown M | 0 | 2 | 3 | 2 | 11 | 22 | 14 | 3 | 4 | 10 | 14 | 10 | 24 | 24 | 7 | 7 | 7 | 11 |
| crown MC | 0 | 10 | 9 | 10 | 6 | 19 | 11 | 5 | 10 | 9 | 12 | 9 | 15 | 20 | 10 | 11 | 8 | 13 |
| crown MCH | 6 | 7 | 11 | 8 | 24 | 42 | 38 | 21 | 11 | 34 | 44 | 36 | 68 | 73 | 22 | 22 | 16 | 34 |
| crown MMo | 7 | 2 | 5 | 2 | 13 | 26 | 17 | 10 | 12 | 14 | 18 | 12 | 40 | 41 | 13 | 12 | 13 | 16 |
| crown MCMo | 27 | 14 | 22 | 19 | 13 | 26 | 14 | 19 | 11 | 29 | 43 | 30 | 40 | 61 | 32 | 32 | 25 | 22 |
| crown MH | 0 | 6 | 10 | 10 | 11 | 32 | 17 | 7 | 8 | 14 | 18 | 13 | 22 | 24 | 14 | 11 | 15 | 14 |
| crown H | 4 | 8 | 14 | 11 | 21 | 46 | 24 | 13 | 3 | 15 | 22 | 19 | 48 | 70 | 22 | 18 | 13 | 36 |
| crown D | 17 | 45 | 46 | 52 | 49 | 74 | 68 | 42 | 25 | 44 | 72 | 44 | 87 | 87 | 55 | 54 | 59 | 73 |
| crown MD | 23 | 22 | 28 | 26 | 28 | 44 | 34 | 28 | 23 | 30 | 45 | 28 | 52 | 52 | 34 | 32 | 25 | 29 |
| crown MO | 1 | 1 | 1 | 1 | 9 | 14 | 12 | 5 | 1 | 9 | 13 | 10 | 18 | 20 | 5 | 5 | 6 | 3 |
| crown MB | 1 | 2 | 0 | 2 | 9 | 18 | 16 | 3 | 7 | 11 | 15 | 11 | 27 | 28 | 3 | 3 | 2 | 4 |
| crown MMi | 0 | 1 | 3 | 3 | 11 | 20 | 14 | 10 | 7 | 9 | 15 | 10 | 28 | 24 | 12 | 12 | 8 | 7 |
| crown CH | 36 | 46 | 45 | 49 | 38 | 60 | 49 | 45 | 20 | 40 | 50 | 22 | 70 | 70 | 55 | 54 | 29 | 31 |
| brood R | 4 | 8 | 10 | 8 | 10 | 15 | 11 | 8 | 6 | 7 | 15 | 19 | 20 | 50 | 9 | 15 | 17 | 96 |
| brood R3S1 | 4 | 11 | 13 | 14 | 13 | 21 | 14 | 13 | 6 | 11 | 15 | 18 | 25 | 46 | 16 | 19 | 22 | 54 |
| brood R1S1 | 11 | 14 | 17 | 19 | 18 | 30 | 21 | 20 | 10 | 17 | 26 | 22 | 33 | 39 | 22 | 24 | 32 | 41 |
| brood R1S3 | 17 | 19 | 22 | 22 | 21 | 28 | 24 | 26 | 14 | 23 | 34 | 23 | 32 | 32 | 27 | 27 | 27 | 27 |
| brood S | 0 | 7 | 7 | 7 | 6 | 13 | 14 | 9 | 10 | 18 | 24 | 19 | 15 | 21 | 12 | 11 | 13 | 8 |
| brood B | 6 | 9 | 12 | 12 | 14 | 22 | 19 | 9 | 6 | 8 | 26 | 22 | 33 | 91 | 12 | 12 | 25 | 9 |
| brood RSB | 15 | 22 | 24 | 25 | 23 | 38 | 26 | 24 | 17 | 23 | 34 | 25 | 48 | 47 | 27 | 30 | 34 | 32 |
| brood TC | 5 | 14 | 20 | 20 | 18 | 34 | 26 | 24 | 13 | 21 | 28 | 34 | 55 | 71 | 29 | 27 | 33 | 86 |
| brood TCS | 4 | 16 | 21 | 14 | 20 | 36 | 28 | 18 | 13 | 24 | 35 | 24 | 38 | 38 | 25 | 25 | 27 | 30 |
| brood VC | 0 | 2 | 5 | 2 | 5 | 22 | 16 | 2 | 0 | 14 | 22 | 16 | 33 | 33 | 2 | 7 | 1 | 0 |
| brood StC | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 84 |
| brood RSTd | 13 | 22 | 31 | 33 | 27 | 43 | 32 | 30 | 12 | 26 | 51 | 31 | 57 | 60 | 33 | 37 | 46 | 44 |
| brood RSy | 9 | 13 | 18 | 18 | 19 | 33 | 21 | 25 | 10 | 18 | 26 | 22 | 33 | 34 | 28 | 28 | 28 | 30 |
| clockwork K | 8 | 23 | 28 | 23 | 21 | 42 | 32 | 29 | 17 | 29 | 53 | 46 | 73 | 79 | 33 | 37 | 45 | 91 |
| clockwork KW | 13 | 23 | 34 | 32 | 29 | 72 | 60 | 49 | 20 | 38 | 71 | 68 | 85 | 97 | 61 | 67 | 67 | 98 |
| clockwork KN | 14 | 49 | 55 | 58 | 69 | 82 | 84 | 70 | 32 | 70 | 82 | 82 | 97 | 97 | 71 | 70 | 85 | 95 |
| clockwork KP | 15 | 30 | 51 | 35 | 37 | 85 | 87 | 29 | 28 | 37 | 73 | 44 | 94 | 95 | 35 | 35 | 24 | 88 |
| clockwork P | 2 | 2 | 14 | 9 | 19 | 66 | 52 | 12 | 4 | 12 | 16 | 11 | 77 | 89 | 14 | 12 | 9 | 51 |
| clockwork Sp | 26 | 81 | 83 | 79 | 70 | 87 | 88 | 78 | 59 | 78 | 92 | 82 | 94 | 97 | 77 | 78 | 83 | 89 |
| clockwork KSp | 20 | 59 | 71 | 63 | 55 | 82 | 80 | 68 | 28 | 70 | 77 | 72 | 90 | 88 | 70 | 73 | 78 | 91 |
| clockwork KB | 15 | 36 | 42 | 39 | 39 | 84 | 81 | 53 | 14 | 25 | 65 | 27 | 90 | 87 | 59 | 60 | 62 | 90 |
| clockwork Se | 17 | 21 | 16 | 11 | 51 | 49 | 35 | 55 | 51 | 40 | 40 | 39 | 54 | 52 | 32 | 28 | 88 | 98 |
| clockwork KSe | 48 | 52 | 50 | 64 | 58 | 88 | 70 | 49 | 29 | 44 | 73 | 67 | 95 | 95 | 46 | 42 | 87 | 98 |
| clockwork O | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 0 | 61 |
| clockwork CW | 10 | 41 | 48 | 49 | 27 | 62 | 51 | 23 | 14 | 17 | 37 | 16 | 93 | 93 | 28 | 29 | 22 | 68 |
| clockwork KGW | 16 | 52 | 58 | 58 | 57 | 82 | 82 | 79 | 43 | 86 | 91 | 89 | 93 | 93 | 79 | 79 | 81 | 97 |
| clockwork KPN | 14 | 21 | 35 | 33 | 57 | 79 | 74 | 30 | 22 | 33 | 58 | 42 | 92 | 94 | 31 | 31 | 22 | 96 |

