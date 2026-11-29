# AI harass, the Clockwork: tables

Read from the Clockwork computer's side. Score: won 2, led 1 (10% ahead at the bell, income + 2 x army), even 0, trailed -1, lost -2. Workers lost = its workers killed by 8:00; halls lost = Clocktowers lost over the game; enemy workers killed = by the Clockwork, over the whole game. Paired = against the base arms (base and base2: the mean of their scores on a tag) on the same tags (same map, seed and sides): better / worse games, the mean change of the score, its t, and a two-sided sign test.

## Against the harass practice player (to 15:00)

| arm | games | W-w-=-l-L | won or led | mean score | income 8:00 | workers 8:00 | workers lost by 8:00 | halls lost | enemy workers killed | paired v base (better/worse, mean, t, sign p) |
|---|---|---|---|---|---|---|---|---|---|---|
| base | 12 | 7-3-0-1-1 | 10 | +1.17 | 8652 | 36.3 | 10.8 | 0.25 | 38.2 |  |
| base2 | 12 | 8-2-0-2-0 | 10 | +1.33 | 8703 | 38.6 | 8.2 | 0.08 | 38.1 |  |
| flex | 12 | 6-6-0-0-0 | 12 | +1.50 | 8779 | 39.8 | 6.3 | 0.00 | 39.1 | 4/5, +0.25, t 0.7, p 1.00 |
| gather | 12 | 7-4-0-1-0 | 11 | +1.42 | 8890 | 38.7 | 7.8 | 0.25 | 39.7 | 5/3, +0.17, t 0.8, p 0.73 |
| hitback | 12 | 5-7-0-0-0 | 12 | +1.42 | 8875 | 39.4 | 6.7 | 0.00 | 34.4 | 5/5, +0.17, t 0.5, p 1.00 |
| hitback_v1 | 12 | 3-5-0-3-1 | 8 | +0.50 | 8518 | 35.1 | 9.9 | 0.58 | 26.0 | 2/8, -0.75, t -2.1, p 0.11 |
| kept | 12 | 7-4-1-0-0 | 11 | +1.50 | 8971 | 40.3 | 5.7 | 0.00 | 44.2 | 5/4, +0.25, t 0.6, p 1.00 |
| raid | 12 | 7-4-0-1-0 | 11 | +1.42 | 8575 | 38.3 | 8.6 | 0.25 | 39.0 | 4/3, +0.17, t 0.9, p 1.00 |

By enemy faction (mean score / income at 8:00):

| arm | crown | clockwork | brood |
|---|---|---|---|
| base | +1.50 / 8226 (4) | +1.75 / 9900 (4) | +0.25 / 7828 (4) |
| base2 | +0.75 / 8000 (4) | +2.00 / 10353 (4) | +1.25 / 7756 (4) |
| flex | +1.50 / 8271 (4) | +1.25 / 9735 (4) | +1.75 / 8331 (4) |
| gather | +1.50 / 8462 (4) | +1.75 / 10134 (4) | +1.00 / 8073 (4) |
| hitback | +1.25 / 8266 (4) | +1.75 / 10110 (4) | +1.25 / 8249 (4) |
| hitback_v1 | +1.25 / 8433 (4) | +0.75 / 10032 (4) | -0.50 / 7090 (4) |
| kept | +1.25 / 8614 (4) | +1.50 / 9940 (4) | +1.75 / 8358 (4) |
| raid | +1.00 / 7996 (4) | +2.00 / 10081 (4) | +1.25 / 7649 (4) |

## Against the Hard OPTIMAL computers (to 20:00)

| arm | games | W-w-=-l-L | won or led | mean score | income 8:00 | workers 8:00 | workers lost by 8:00 | halls lost | enemy workers killed | paired v base (better/worse, mean, t, sign p) |
|---|---|---|---|---|---|---|---|---|---|---|
| base | 12 | 3-0-2-1-6 | 3 | -0.58 | 9406 | 42.4 | 5.3 | 2.08 | 18.2 |  |
| base2 | 12 | 2-0-0-3-7 | 2 | -1.08 | 9384 | 42.1 | 6.0 | 2.92 | 15.9 |  |
| flex | 11 | 1-1-2-3-4 | 2 | -0.73 | 9320 | 41.6 | 7.0 | 2.36 | 11.6 | 5/2, +0.23, t 0.8, p 0.45 |
| gather | 12 | 4-1-0-3-4 | 5 | -0.17 | 9576 | 41.6 | 7.2 | 1.58 | 23.6 | 6/3, +0.67, t 1.5, p 0.51 |
| hitback | 12 | 1-1-0-1-9 | 2 | -1.33 | 9298 | 42.8 | 4.8 | 3.33 | 13.1 | 2/6, -0.50, t -1.3, p 0.29 |
| hitback_v1 | 12 | 2-2-0-2-6 | 4 | -0.67 | 9374 | 41.8 | 6.4 | 2.17 | 15.3 | 6/3, +0.17, t 0.4, p 0.51 |
| kept | 12 | 3-1-1-2-5 | 4 | -0.42 | 9476 | 41.6 | 6.7 | 1.83 | 21.5 | 5/3, +0.42, t 1.1, p 0.73 |
| raid | 12 | 3-0-3-3-3 | 3 | -0.25 | 9478 | 43.0 | 5.3 | 2.08 | 23.4 | 7/3, +0.58, t 1.0, p 0.34 |

By enemy faction (mean score / income at 8:00):

| arm | crown | clockwork | brood |
|---|---|---|---|
| base | -1.00 / 9671 (4) | +0.00 / 10060 (4) | -0.75 / 8488 (4) |
| base2 | -1.75 / 9715 (4) | +0.50 / 10194 (4) | -2.00 / 8245 (4) |
| flex | -1.25 / 9989 (4) | +0.33 / 9427 (3) | -1.00 / 8570 (4) |
| gather | -0.75 / 10026 (4) | +1.00 / 10372 (4) | -0.75 / 8331 (4) |
| hitback | -1.75 / 9652 (4) | -1.00 / 10130 (4) | -1.25 / 8111 (4) |
| hitback_v1 | -1.00 / 9814 (4) | -0.25 / 9789 (4) | -0.75 / 8518 (4) |
| kept | -1.00 / 9658 (4) | +0.50 / 10149 (4) | -0.75 / 8622 (4) |
| raid | -0.75 / 9972 (4) | -1.25 / 9868 (4) | +1.25 / 8594 (4) |

