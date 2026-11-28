# What the ElevenLabs music already covers (so new pieces don't repeat it)

Made 2026-11-28 for the next batch of prompts (the owner has ~37,000 credits left until 28 December). Measured from the
33 untouched downloads in art/audio_src/music_elevenlabs/ (librosa for beat and key, ffmpeg EBU R128 for the loudness
range). Beat and key are rough guesses by a program: the beat can be read double or half, the key's major/minor can
flip. Instruments are from the prompts in SOURCES.txt.

| piece | where | length | beat (rough) | key (rough) | loudness range |
|---|---|---|---|---|---|
| Campaign of the Crown | Crown opening | 2:00 | 51 | D major | 4.5 LU |
| Ceremonial Advance | Crown opening | 1:55 | 117 | Bb major | 13.3 LU |
| Musketeer Charge | Crown skirmish | 1:50 | 117 | G minor | 5.8 LU |
| Skirmish March | Crown skirmish | 2:00 | 144 | D minor | 16.4 LU |
| March of the Iron Standard | Crown full battle | 2:00 | 129 | D minor | 5.1 LU |
| Battle March of Triumph | Crown full battle | 2:00 | 123 | D minor | 5.4 LU |
| Battle Of The Fallen Banner | Crown full battle | 2:00 | 144 | D minor | 8.9 LU |
| Dawn Over the Colony | Crown calm | 2:00 | 161 | F major | 7.0 LU |
| Clockwork Awakening | Clockwork opening | 2:00 | 96 | C minor | 16.6 LU |
| Clockwork Skirmish | Clockwork skirmish | 2:00 | 144 | D minor | 14.0 LU |
| Forge Of Iron Command | Clockwork full battle | 2:00 | 129 | C major | 11.0 LU |
| Clockwork Host | Clockwork full battle | 2:00 | 144 | D major | 10.9 LU |
| Clockmakers Waltz | Clockwork calm | 2:00 | 172 | G minor | 6.7 LU |
| Swamp Queen Awakening | Brood opening | 1:00 | 144 | A minor | 18.2 LU |
| Swamp Hunt Frenzy | Brood skirmish | 2:00 | 112 | E minor | 15.1 LU |
| Stampede of the Ancients | Brood full battle | 2:00 | 117 | D minor | 10.3 LU |
| Swamp Hunt | Brood full battle | 2:00 | 152 | Eb major | 16.4 LU |
| Swamp After Dark | Brood calm | 2:00 | 136 | D major | 7.8 LU |
| Crown Of Ashes | menu | 2:00 | 89 | D minor | 9.4 LU |
| Clockwork Mourning | menu | 2:30 | 117 | D minor | 18.6 LU |
| Heart of the Mire | menu | 2:30 | 117 | D minor | 17.8 LU |
| The Last Study | hub (King) | 2:00 | 112 | D major | 5.0 LU |
| Spring Wound Remembrance | hub (Hollweg) | 2:00 | 92 | A minor | 9.5 LU |
| Riverside Station at Night | hub (Lindqvist) | 2:00 | 72 | D minor | 17.8 LU |
| The Thirteenth Hour | mission c01 | 2:00 | 144 | D minor | 16.2 LU |
| The Barricades Of Paris | mission a06 | 2:00 | 81 | A minor | 5.1 LU |
| Fire Over Rome | mission a07 | 2:00 | 129 | Bb major | 3.0 LU |
| Crown of Triumph | Crown win | 0:30 | 123 | D major | 2.9 LU |
| Fall of the Crown | Crown defeat | 0:30 | 144 | D major | 3.3 LU |
| Clockwork Triumph | Clockwork win | 0:30 | 112 | C major | 2.8 LU |
| March of Stalled Gears | Clockwork defeat | 0:30 | 99 | D minor | 14.5 LU |
| Reptile War Triumph | Brood win | 0:30 | 117 | C minor | 4.5 LU |
| Last Beat in the Swamp | Brood defeat | 0:30 | 72 | C minor | 5.2 LU |


## What repeats

1. **The key of D.** 18 of the 33 are in D (12 D minor, 6 D major). Every faction, every role. A new piece must name a
   different key.
2. **One speed.** Most fighting pieces sit at about 112-144 beats a minute. Nothing fast and light, few slow ones,
   only two in three-time (the Clockmaker's Waltz, Dawn Over the Colony's minuet).
3. **The Crown is seven baroque marches.** Both openings, both skirmishes and all three full battles are the same band:
   trumpets, snare, timpani, strings, often organ. Only ONE Crown calm piece.
4. **The Clockwork always ticks.** Ticking, music box, ratchets and anvils in nearly every piece.
5. **The Brood is always the same four sounds.** Throat choir, bone flute, log drums or taiko, low strings.
6. **Still flat** (loudness range under 6 LU, real music ~12): Campaign of the Crown 4.5, March of the Iron Standard
   5.1, Battle March of Triumph 5.4, Musketeer Charge 5.8, Fire Over Rome 3.0, The Barricades of Paris 5.1, The Last
   Study 5.0. Clockwork Mourning may have a sung voice (made before the instrumental switch was set): listen to it.

## How many each role has (ElevenLabs only)

| faction | opening | skirmish | full battle | calm |
|---|---|---|---|---|
| Crown | 2 | 2 | 3 | 1 |
| Clockwork | 1 | 1 | 2 | 1 |
| Brood | 1 | 1 | 2 | 1 |

Plus 3 menu overtures, 3 hubs (King, Hollweg, Lindqvist), 3 missions (Nuremberg, Paris, Rome) and 6 win/defeat stings.

## So the next pieces should

- Fill the thin roles first: **Crown calm** (a second one), **Clockwork opening, skirmish and calm**, **Brood opening,
  skirmish and calm**. That is 7 pieces, each a second voice for its role. No more Crown full battles.
- Name the key, the time and the speed in every prompt, and never D. Spread them: E minor, F# minor, B minor, C minor,
  G minor, A major, E-flat major; some in 3/4 or 6/8; some slow (60-80), one fast and light.
- Change the band, keep the faction's colour:
  - **Crown:** church and court instead of the parade ground: organ and men's choir humming, viol consort, lute and
    recorder, a pavane or a sarabande; a single fife and side drum far off. No trumpet fanfare.
  - **Clockwork:** keep one clock sound, drop the music box: steam whistles, a pipe organ's low pedal, bowed metal,
    hammered dulcimer, a 5/4 or 7/8 machine rhythm, a cello line that sounds human (the guild's hands).
  - **Brood:** the Brazilian forest instead of the throat choir: surdo and atabaque drums, berimbau, rain stick,
    water drums, low contrabassoon growls, a single wooden flute far away.
- Act 3 mission themes later: Africa (kora, balafon, talking drum under strings), the Indies (sitar or shehnai with
  a Portuguese guitar, monsoon rain), the Southern Seas (sea shanty fiddle, concertina), the Cold Forge (bowed glass,
  low brass, wind).
