# ChatGPT work saved for later

Art requests the owner approved, to make in ChatGPT when he does the next art round. Each request stands alone
(at most 3 reference pictures).

## Sprite fixes from the owner's look (2026-12-09), TO DO

Each is a redraw of one strip (the "diagonally down" view = south-east, `_se`; the game mirrors it for south-west).
Write each request to stand alone, with the strip itself and at most two other references (the unit's south or east
strip of the same animation to keep the design).

1. DONE 2026-12-12 (ChatGPT, art/redraws/grub_walk_se_chatgpt.png). **Grub walk, south-east** (`assets/units/grub/walk_se.png`, 6 frames of 42 x 29): the legs hardly move, so it
   slides rather than walks; and the head is too wide in this view (wider than in walk_s / walk_e). Redraw with a
   clear leg cycle (the legs on each side stepping in turn) and the head as narrow as in the other views.
2. DONE 0.38.484 (the whole Tyrant Challenger redrawn hunched, all 20 strips). **Tyrant Challenger walk, south-east** (`assets/units/tyrant_challenger/walk_se.png`, 6 frames of 88 x 64): the
   legs are hallucinated (extra or merged toes and shins that change from frame to frame). Redraw with two clean
   legs in a run cycle, the same body, crest and colours as the strip.
3. DONE 2026-12-12 BY HAND (ChatGPT kept inventing a simpler machine; the spare resting arm was erased from frames 2-5 in code; attack_l_se is the same strip, as before). **Pendulum attack, south-east** (`assets/units/pendulum/attack_r_se.png` and `attack_l_se.png`, 6 frames of
   130 x 91): during the swing (frames 2 to 5) it shows THREE arms: the swinging arm is added while both resting
   arms stay drawn. It has only two arms: the arm that swings must leave its resting place. The high swing
   (`attack_hi_r_se` / `attack_hi_l_se`) is drawn right and can be the reference for how the swinging arm leaves.

After each comes back: import it over the strip (the unit's importer in tools/, same frame size and feet), look at
it in the animation viewer, and cross the item off here.

4. **Brood Mother laying, the rearing-up pose**: DONE WITHOUT CHATGPT (0.38.431, owner 2026-12-09: "the only image I
   don't like is when she is rearing up the moment she pops an egg; I like when she is just laying down"). Her stage 1
   laying strip (`assets/units/brood_mother/lay_se.png` and `glow_lay_se.png`) now plays frames 0, 1, 1, 4, 4, 5 of the
   old strip: the two rearing frames are gone, she stays down and the egg simply appears. Stages 2 and 3 only lift the
   head a little and were left alone. Only if a real "pop" pose is wanted later: redraw from scratch, without the old
   strip as a reference.

## The Naturalist's world map as FIELD NOTES (owner 2026-12-03 10:50: "Good idea... save it for the chatgpt work later") DONE: drawn as the Naturalist's five ink maps (art/campaign/warmap_skins/ink_*), already in the game.

Why: the Brood's world war map (campaign/warmap_art/painted_chart_world.jpg) looks too close to the Crown's map. It
should look like a scientist's working notebook, not a royal chart.

Reference pictures to attach (3): campaign/warmap_art/painted_chart_world.jpg (the coastlines to keep),
campaign/warmap_art/painted_world.jpg (to show what it must NOT look like), one Brood creature picture
(assets/units/raptor or the Brood Mother portrait) for the margin sketches.

Prompt:

> Redraw this world map as two facing pages of an 18th-century naturalist's field notebook. Keep the same coastlines,
> the same flat projection and the same framing, so places sit where they are on the first picture. Style: brown iron
> gall ink and pencil on worn, stained cream paper; coasts drawn in fine ink with pencil shading on the land; no gold,
> no royal cartouche, no ships, no compass rose like the second picture. In the margins and in the empty seas: pencil
> and ink sketches of reptilian creatures like the third picture (a head study, a skeleton of a clawed foot, an egg
> clutch measured with a ruler, a raptor running), with small handwritten-looking scribbles that are NOT readable
> words, arrows pointing at the sketches, a pressed leaf taped in a corner, a coffee ring, a few drops of ink. A thin
> stitched spine down the middle. Muted sepia colours only, with a little faded green watercolour on the jungles.
> Wide landscape picture, same size as the first picture.

After it comes back: put it in art/campaign/warmap_skins/, then fit it like the other painted sheets
(tools/campaign/fit_warmap_paintings.py; check the places land on the right coasts with `--check`), and in code give
the Brood's view pencil cross-hatched regions and pinned specimen labels for armies (WWMap / WarMap skins).

## Painted mission pins for the Clockmaker's and the Naturalist's maps (owner 2026-12-10): DONE 2026-12-12 (art/campaign/warmap_brass_pins_chatgpt.png, warmap_chart_pins_chatgpt.png; campaign/warmap_art/pin_brass_* / pin_chart_*, drawn by WarMap when present)

Why: on the King's map every mission is a painted wax seal (campaign/warmap_art/seal_<line>.png), but the Clockmaker's
brass map and the Naturalist's map still draw their pins in code (WarMap._draw_gear_pin, _draw_tag_pin). Two requests,
each a sheet laid out exactly like the wax seals: a 4 x 2 grid on flat magenta (#FF00FF), top row whole, bottom row
the same four damaged (a place lost), left to right: the Crown (purple, a crown), the Clockmaker (amber, a gear), the
Naturalist (green, a reptile eye), the crossings (gold, a star).

Request 1, THE BRASS MAP'S TOKENS. Attach: art/campaign/warmap_seals_bright_chatgpt.png (the layout and the four signs),
art/campaign/warmap_skins/brass_world_chatgpt.jpg (the map they sit on).

> Draw a sheet of 8 game map tokens on a flat pure magenta background (#FF00FF), in a 4 by 2 grid like the first
> picture, each token centred in its cell with plenty of magenta around it, nothing touching. Each token is a small
> round brass cog medallion, like a clockmaker's gear with teeth round the rim, seen straight from above, with an
> enamel centre holding a sign: 1 purple enamel with a gold crown, 2 amber enamel with a small gear, 3 green enamel
> with a reptile eye with a slit pupil, 4 deep blue enamel with a gold star. Polished brass with engraved lines, a
> little warm shine, a dark outline, matching the brass map in the second picture. Bottom row: the same four, but
> broken: a cog with two teeth snapped off and a crack across the enamel. No text, no shadows on the background,
> nothing else in the picture. Square picture.

Request 2, THE NATURALIST'S SPECIMEN TAGS. Attach: art/campaign/warmap_seals_bright_chatgpt.png (the layout and the
four signs), art/campaign/warmap_skins/ink_world_chatgpt.png (the map they sit on).

> Draw a sheet of 8 game map markers on a flat pure magenta background (#FF00FF), in a 4 by 2 grid like the first
> picture, each centred in its cell with plenty of magenta around it, nothing touching. Each marker is a naturalist's
> specimen pin: a round coloured glass pin head stuck through a small cream paper tag with a fine ink border, seen from
> above, the tag holding a sign drawn in brown ink with a wash of colour: 1 purple pin, a crown, 2 amber pin, a gear,
> 3 green pin, a reptile eye with a slit pupil, 4 blue pin, a star. Style: iron gall ink and watercolour on old paper,
> like the notebook map in the second picture. Bottom row: the same four, damaged: the tag torn and singed at one
> corner, the glass head cracked. No readable words, no shadows on the background, nothing else. Square picture.

After they come back: save as art/campaign/warmap_brass_pins_chatgpt.png and art/campaign/warmap_chart_pins_chatgpt.png,
cut them like the seals (tools/campaign/import_warmap_art.py: add pin_brass_<line>[_broken].png and
pin_chart_<line>[_broken].png), and have _draw_gear_pin / _draw_tag_pin draw the painted one when it exists (greyed and
padlocked when locked, a gold ring when done, the same as the wax seals).

## Act 1 story tree stills (planned 2026-12-10, docs/campaign_act1_tree.md; none made yet)

Oil-painting stills in the campaign's style (the existing ones in campaign/stills/ are the reference). Prompts get
written with each mission's build doc; this is the list so none is forgotten:
- A01b The Marseille Docks: the port at night, crates of muskets landed under a tarp; Tomasz on the quay.
  BUILT (act1-a01b_marseille): four stand-ins a01b_01..04, the prompts in docs/campaign_a01b_marseille_build.md "Stills". PAINTED 2026-12-12 (ChatGPT, all four).
- A02b The Refugee Road: a02b_01 PAINTED 2026-12-12; 02..05 still stand-ins (campaign/stills/a02b_01..05.jpg); the five prompts are in
  docs/campaign_a02b_refugee_road_build.md "Stills" (the camps, a copy, the road, the line, the barges).
- A03b The Smugglers' River: Valadares in a smugglers' canoe under the plateau's back face, by night. BUILT with stand-ins (campaign/stills/a03b_01..05.jpg); the five prompts are in docs/campaign_a03b_smugglers_build.md "Stills".
- A04b The Barge Workshops: PAINTED 2026-12-12 (ChatGPT, all five a04b_01..05 from docs/campaign_a04b_build.md, art/campaign/stills/a04b_0N.png; and Greta Lanz's portrait, campaign/portraits/greta.png).
- A05b The Long Way Down: PAINTED 2026-12-12 (a05b_01 THE VILLAGE, a05b_02 THE FORD, from docs/campaign_a05b_long_way_build.md).
- A06b The Paris Pulpits: BUILT (act1-a06b_pulpits); three stills a06b_01 THE CATECHISMS, a06b_02 THE PULPIT, a06b_03 THE
  WALKOUT, prompts in docs/campaign_a06b_pulpits_build.md "Stills" (stand-ins in campaign/stills/ now). All three PAINTED 2026-12-12.
- A07b The Porta Pia: PAINTED 2026-12-12 (a07b_01 THE FURNACE AT FÜRTH, a07b_02 THE PORTA PIA, a07b_03 FATHER FERRER ON THE BRIDGE, from docs/campaign_a07b_porta_pia_build.md).
- The four new choices' stills: Lyon's presses burning OR stacked with catechisms; the Fürth river line OR the barges
  leaving; the convoy's night camp; Rome's two bridges at night.
- Ferrer's martyrdom at the bridge (confirmed 2026-12-10; PAINTED 2026-12-12 as a07b_03), and a later still of his grave / church in Brazil (Act 2).

## The Spitter line's colours (owner 2026-12-11)
The owner: "the Spitter and the Venom Challenger both need their colour scheme swapped: the body has to have a MAJORITY of
the player colour and green has to be the details. Not the whole body player colour, just the majority." And: "it should
be instinctively seen what is what in the blob of units; currently it can be hard to tell apart the Raptor and the
Spitter, and the Tyrant from the Venom Challenger."
THE COLOUR STUDY TO DO FIRST (before any drawing): today both lines are olive green bodies with pure-red (team key) spines
and crests, so in a crowd only the size and pose tell them apart. Proposed reading at a glance, by LINE:
- THE BITERS (Raptor, Tyrant Challenger, Tyrant Sire): keep olive/brown bodies, team colour only on the spines, crest and
  stripes (as now). Dark, earthy, a thin line of team colour.
- THE SPITTERS (Spitter, Venom Challenger, Venom Sire): the body mostly team colour (the back, the flanks, the neck frill;
  about 60-70% of the visible body, the belly and limbs staying a lighter neutral), with BRIGHT VENOM GREEN as the
  details: the glowing throat sac / mouth, the frill's spots, a few dorsal markings, the tail tip. So a Spitter reads as a
  bright team-coloured animal with green highlights, a Raptor as a dark animal with a team-coloured crest.
- Check it on a contact sheet first: every Brood unit at game size, in a crowd, for each of the 8 team colours (pure red
  is the key, so test blue, purple, yellow, green and red teams: a GREEN team's Spitter must still show its venom green
  details, so the details may need to be a yellow-green or a glow that differs from the green team colour). Also keep
  them distinct from the Storm line (flyers) and the Brute. Pick the scheme with the owner before drawing.
- SHAPES TOO (owner 2026-12-12: "maybe we also need to make the silhouettes more distinct"): colour alone fails for
  colour-blind players, in fog and at a glance, so each line also needs its own outline, readable as a black shape at
  game size. Proposed: THE BITERS low and long, head forward, sickle claws, a straight tail, a crest of spikes (a dart
  shape); THE SPITTERS upright, a longer neck held high, an open neck FRILL (a fan behind the head) and a puffed throat
  sac, a shorter body (a "Y" or umbrella shape). The Challengers keep their young form's shape but bigger and heavier
  (the Venom Challenger with a larger frill and two crests, the Tyrant Challenger stockier, a bigger head), so the line
  reads before the size. Test it with a black-silhouette contact sheet of every Brood unit at game size (and at the
  zoomed-out view) before drawing; the owner picks.
- How to draw it: the team key must stay PURE BRIGHT RED (255, 0, 0 family) in the drawings, so ask ChatGPT for the body
  majority in PURE BRIGHT RED and the details in venom green; the game swaps the red for the team colour.
OWNER 2026-12-12 (supersedes the proposals above where they differ): the RAPTOR and TYRANT CHALLENGER are fine, NO
ChatGPT changes for them. Only the SPITTER and the VENOM CHALLENGER change, and the VENOM SIRE (dilophosaurus) is the model:
its big HOOD/frill is the line's mark, so the Spitter and the Venom Challenger get BIGGER HOODS like the Sire's (attach the
Venom Sire's idle as a reference in every Spitter-line request). Sizes were changed in code the same day (0.38.479:
art_scale Raptor x1.2, Spitter x0.5, Venom Challenger x0.8, like the Venom Sire against the Tyrant Sire), so when the new
strips are drawn, import them at the size that matches those scales (or reset the art_scale to 1 and import at the new
size).
OWNER 2026-12-12, LATER (supersedes the "Raptor and Tyrant Challenger need no changes" line above): seen SIDE-ON
(docs: the side-view size sheet), the Tyrant Challenger redrawn in 0.38.466 now stands UPRIGHT, which is the shape the
SPITTER line should own. So the SHAPES by line are:
- DONE 2026-12-12: the Tyrant Challenger redrawn HUNCHED in all 20 strips (art/redraws/tyrant_challenger_<anim>_<dir>_hunched_chatgpt.png; idles from ..._idle_all_hunched_chatgpt.png). Weak: the NE run and the S death read close to a side view.
- THE BITERS (Raptor, Tyrant Challenger, Tyrant Sire): HUNCHED and HORIZONTAL: body level, head low and pushed forward,
  tail straight out behind, like the Raptor and the Tyrant Sire. The TYRANT CHALLENGER must be REDRAWN hunched in every
  strip (idle, walk, attack, death; five views) keeping its two legs and short arms. The Raptor stays as it is.
- THE SPITTERS (Spitter, Venom Challenger, Venom Sire): UPRIGHT: the body tilted up, the neck held high, the BIG HOOD/frill
  open behind the head (the Venom Sire's hood is the model), the team colour as most of the body with venom-green details.
  ALL THREE must be redrawn in every strip (the Venom Sire too, for its upright stance and colours).
- EVERY ONE OF THESE CREATURES HAS ARMS. Say it in EVERY prompt: it stands and runs on its TWO HIND LEGS only; its two
  short ARMS are held up and bent in front of the chest and NEVER touch the ground; exactly two legs on the ground in
  every frame; no four-legged lizard pose. (The arms-drawn-as-legs fault below is the same lesson.)
- Sizes in code now (0.38.480): Raptor x1.2, Spitter x0.7, Venom Challenger x0.8; import the new strips to match.
WHAT TO REDRAW (one request per strip, references at most 3: the unit's current strip + its fixed sibling's posture):
- SPITTER: DONE 0.38.486 (every strip, upright, big hood, red body with venom green; raw sheets art/redraws/spitter_<anim>_<dir>_upright_chatgpt.png, concept art/redraws/spitter_line_concept_chatgpt.png; idle = walk frame 3).
- VENOM CHALLENGER: DONE 0.38.487 (every strip upright, raw sheets art/redraws/venom_challenger_<anim>_<dir>_upright_chatgpt.png). Was: every strip in the new scheme AND on two legs with its short arms up (the arms fault below). Do these
  together: the two strips already drawn for the arms fix (venom_challenger_walk_e_arms_chatgpt.png and
  venom_challenger_idle_all_arms_chatgpt.png) use the OLD colours, so they must be redrawn in the new scheme too
  (use them only as posture references).
- VENOM SIRE: DONE 0.38.491 (walks, attacks five views, death SE, root/rooted/uproot SE; art/redraws/dilophosaurus_<anim>_<dir>_upright_chatgpt.png; idle = walk frame 3; glow_rooted_se overlay kept). Was: the VENOM SIRE (dilophosaurus) in the same scheme (it is also on the arms list below).
- The portraits/icons of the Spitter and the Venom Challenger to match: DONE 0.38.492 (Spitter, Venom Challenger, Venom Sire card icons from art/ui/spitter_line_icons_chatgpt.png, pasted inside the old frames).

## Arms drawn as legs (found 2026-12-10, owner: "What happened to Tyrant Challenger arms? It only has legs")
The Tyrant Challenger was redrawn on two legs in 0.38.466 (every strip). The same fault (short arms drawn as front legs, the creature on all fours) is in:
- VENOM CHALLENGER: started. art/redraws/venom_challenger_walk_e_arms_chatgpt.png (run, side) and venom_challenger_idle_all_arms_chatgpt.png (idle, five views S SE E NE N) are drawn, NOT imported. Still to draw, in the same ChatGPT chat style as the Tyrant Challenger's ("Draw Tyrant Run Cycle"): runs SE S NE N, bites in five views, deaths in five views. The new drawing leans toward the Tyrant Challenger's body: check that the Venom Challenger keeps its own slimmer look before importing.
- DONE 0.38.493 / 0.38.491: TYRANT SIRE (tyrannosaur) and VENOM SIRE (dilophosaurus) redrawn upright, every strip. Was: both concepts are two-legged (art/redraws/dilophosaurus_concept_chatgpt.png); their walks, idles and attacks run on all fours. Their root / rooted / lay / nest strips crouch on the ground and may be fine.
Import like the Tyrant Challenger: tools/import_sa_strip.py with SA_BY=width at one scale for every strip of the unit (docs/art_style_inconsistency.md).

## DONE 2026-12-12 (eat_<dir>.png, hunched, played by FRENZY's bite): Tyrant Challenger EATING strip (frenzy-look, owner 2026-12-11: "also an animation of the Tyrant Challenger eating")
Today FRENZY's bite plays the attack strip (`attack_<dir>`, 6 frames of 88 x 64) for 0.65 s and code pulls the prey in
and shrinks it (scripts/frenzy_look.gd). A real EATING strip would replace that bite: one request a view (S, SE, E, NE,
N; the game mirrors SE/E/NE for the west), each standing alone.

References to attach (at most 3), for the south-east request:
1. `art/redraws/tyrant_challenger_attack_se_arms_chatgpt.png` (its bite, the same view: the design and the arms)
2. `art/redraws/tyrant_challenger_idle_se_arms_chatgpt.png` (standing, the same view)
3. `assets/units/raptor/idle_se.png` (the prey it eats)
(for the other views use the same two Tyrant Challenger files of that view, `..._attack_<dir>_arms_chatgpt.png` and
`..._idle_<dir>_arms_chatgpt.png`, plus the Raptor; for N the Raptor's `idle_n.png`).

Prompt (south-east):
```
Pixel-art sprite strip, 6 frames side by side, each frame 88 x 64 pixels, on a flat navy background RGB (0, 22, 48), no
ground shadow, no text. The creature is the TYRANT CHALLENGER from the first two pictures: the same body, olive scales,
the same red crest and back spines, standing on its TWO hind legs, its short arms held up in front of its chest (never
on all fours), seen from the south-east (facing down and to the right), feet at the same spot in every frame. It EATS a
small creature like the one in the third picture, lying in front of it: frame 1 it looks down at the prey, frame 2 it
lowers its head and opens its jaws wide, frame 3 the jaws close on the prey, frame 4 it lifts its head with the prey's
tail hanging from its mouth, frame 5 it throws its head back and gulps (the prey gone, the throat bulging), frame 6 it
stands again, mouth shut, a little blood on the jaw. Keep the crest and spines exactly the red of the first picture
(pure red is the team colour). Same scale, outline and lighting as the references.
```
Import with tools/import_sa_strip.py (SA_BY=width, the unit's scale), as `eat_<dir>.png`, add "eat_*" to the unit's frames
in scripts/art_data.gd, and have Unit._anim_name return "eat" instead of "attack" while FrenzyLook.biting (and BITE
follows the strip: 6 frames at 9 a second).
