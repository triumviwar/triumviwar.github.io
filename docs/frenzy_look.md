# The Frenzy's eye and the eating bite (frenzy-look, December 2026)

The owner, 11 December 2026, from playing:
"Frenzy needs an indicator like marine stim has."
"Also an animation of the Tyrant Challenger eating."
Then: "a red eye on top of the unit like the steam indicator, only that would suffice, and as it fades the eye starts to
close to indicate the frenzy is ending, when it closes the frenzy faded and the eye vanished."

## What it looks like now

### The eye
- A frenzied Tyrant Challenger has one red reptile eye floating over it.
- It sits where the stun stars sit: just over its picture, or over its health bar when that shows.
- It is about the size of a band buff icon. It has a slit pupil, a hot orange middle and a soft red glow.
- It opens in a quarter of a second when the frenzy starts.
- It stays wide open for most of the frenzy.
- Over the last third of the frenzy the lids close, slowly at first, then faster.
- When it is shut, the frenzy is over and the eye is gone.
- It follows the overlay opacity setting, like the other marks over units.
- That is the only frenzy mark on the unit. No red body, no trails, no glow on the ground.

### The card
- While it bites: "EATING: it bites down on its meal; the frenzy starts when the jaws close".
- While frenzied: "FRENZY: 9 s (+29% speed, +44% damage)", counting down.
- Both are translated into Portuguese and Spanish.

### The bite
- Frenzy is no longer an instant gulp.
- The Challenger turns to the creature and plays its bite animation, about two thirds of a second. It stands still.
- The creature is held, pulled in toward its jaws, and shrinks and fades.
- Small white fangs snap shut on it.
- At 0.42 seconds the jaws close. The creature is gone with a red spatter, a few bits thrown up, and a crunch sound.
- That is when the frenzy starts, and the eye opens.
- If the creature dies before the jaws close, nothing is eaten, there is no frenzy, and the cooldown is given back.
- The frenzy's numbers are unchanged: speed, damage and length still go by the meal, as before.
- The cooldown starts with the bite, so it can't be cast twice.

## Pictures
In docs/shots/frenzy_look/:
- 1_before, 2_the_bite, 3_the_crunch, 4_frenzied_eye_open, 5_eye_half_shut, 6_eye_nearly_shut, 7_frenzy_over_eye_gone.
- 8_eye_open_to_shut: the eye alone, big, from open to nearly shut.
- sheet: all of them on one page.
Made with tools/shot_frenzy_look.gd.

## What changed in the code
- New scripts/frenzy_look.gd (FrenzyLook): the bite, the prey being pulled in, the crunch, the eye, the card line.
- scripts/brood_spells.gd: FRENZY now starts the bite. The meal and the frenzy happen in frenzy_eat, at the crunch.
- scripts/unit.gd: the bite holds it still and plays its attack strip; the look runs each frame while it matters.
- scripts/ui/hud.gd: the card line.
- The old red pulse on the sprite did nothing: the team colour shader ignores the sprite's tint colour. It is gone.
- Everything lives in the unit's Brood state, so it is saved, sent online and kept in replays.
- Cheap on phones: only frenzied or biting units are on the eye's list, and nothing off screen is drawn.

## Tests
- tools/test_frenzy_look.gd (new): the bite, the crunch, the eye opening and closing, the card, a prey that dies first.
- tools/test_brood_devour.gd: updated for the bite (it waits for the jaws to close; the eye replaces the tint check).
- Both pass. Both end with Godot's usual abort when the test closes, the same as before this change.

## For later
- A real EATING strip from ChatGPT: the prompt is in docs/chatgpt_later.md. Today the bite reuses the attack strip.

## Choices for the owner
1. The eye closes over the last 35% of the frenzy (CLOSE_SHARE). A frenzy lasts 6 to 14 seconds, so the closing takes
   2 to 5 seconds. Say if it should close over a fixed time instead.
2. I could not find a "steam indicator" over units in the game. I put the eye where the stun stars go and made it the
   size of a band buff icon. Say if you meant a different mark, and I will match it.
3. The eye shows for everyone who can see the unit, enemies too, like the stun stars. A frenzy is something the enemy
   should see coming.
4. The bite's small white fangs and the crunch bits are drawn in code. They go when the real eating strip comes in.
5. Body tint: dropped, as you asked. The red eye alone reads clearly in the pictures.
