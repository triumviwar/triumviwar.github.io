
## Round 3 (2026-11-14, 0.37.10): battle_current7.png = assets/menu/battle.jpg
The owner's ten marks (priest's hat, disappearing soldiers, stray cloth, sword, clock soldier striking nothing, spring
head, pendulum showing its clock from behind, the Spitter spitting from under its jaw, the clock soldiers attacking the
Brood showing clocks) and his follow-ups. Hat: ChatGPT edit r3_hat_gpt.png, only the hat blended (SIFT-aligned). Gunner:
r3_musket_gpt.png, only the flintlock. Firing line: r3_musket_line_gpt.png, the guns/arms band only, the heads kept.
Spitter: round-2 ChatGPT repaint with its red spines turned green. Right side: the original walkers and springers; the
soldiers the owner marked yellow show their backs: each clock face covered by the body's red (inpainted) and a painted
winding key cut from the round-2 ChatGPT repaint (tools/menu_fix_backs.py); those he marked blue keep their clocks.


## Every unit on the menu (owner 2026-12-02: "the brass serpent and the crown band to the main menu still, all units should be there")

Two crop repaints, blended in by tools/menu_fix_composite.py like the others (save ChatGPT's answer as
art/menu_fix/<name>_fixed.png, then `python3 tools/menu_fix_composite.py --onto <name>`: it lays the repaint onto the painting as shipped. Never run the script without --onto now: a full rebuild from battle_full.png loses the later passes, the Brood's green spines among them). The crops are cut from the CURRENT painting (assets/menu/battle.jpg).

### g1_band: the Crown's marching band (box 60,420 to 560,760)
Attach: art/menu_fix/g1_band_crop.png, docs/redraw_refs/menu_all_units/crown_band_ref.png

> Repaint the first picture exactly as it is (same oil-painting style, same light, same smoke, same people in the same
> places, same size and framing), but add the Crown's marching band in the gunsmoke behind the musket line, in the
> middle of the picture: a drummer with a white-and-gold side drum, a fifer playing a wooden fife and a bagpiper with
> his pipes and drones, marching in a row, in the Crown's PURPLE coats with gold trim, white breeches, black tricorne
> hats with a white plume. The second picture shows the three musicians (it shows them in red: paint them PURPLE like
> the soldiers). They are a little smaller than the musketeers in front, half veiled by the smoke. Change nothing
> else. No text.

### g2_serpent: the Brass Serpent (box 860,560 to 1400,900)
Attach: art/menu_fix/g2_serpent_crop.png, docs/redraw_refs/menu_all_units/brass_serpent_ref.png

> Repaint the first picture exactly as it is (same oil-painting style, same light, same people, cannon and clockwork
> soldiers in the same places, same size and framing), but add the Clockwork's Brass Serpent: a long mechanical snake
> made of red-enamelled brass segments joined by gears, a clock face on its head, iron teeth, as in the second
> picture. It slithers out from under the stone bridge's arch along the muddy stream, its body curving through the
> mud toward the purple-coated gunner, jaws open. It is about as long as the cannon and as thick as a soldier's
> chest. Change nothing else. No text.


## The owner's three circles (2026-12-03)
- g3_smoke: the smoke with no source in the middle -> a Crown mortar team firing (its blast is the smoke), musketeers moving up.
- g4_key: a clockwork soldier with no wind-up key. ChatGPT's repaint of the crop ghosted when blended (its soldiers did not
  line up), so only the KEY was laid in: one frame of the game's own painted key (art/redraws/wind_key/wind_key_chatgpt.png,
  saved as g4_key_sprite.png, 30 px, warmed) on the soldier's back at (1356, 586). g4_key_fixed.png is kept, not blended.
- g5_sword: a blade cut off at a shield's edge -> its point striking the shield with sparks ("use" box: the blade only).

## The owner's own fixes, polished (2026-12-03, replaces the three-circles pass)
The owner disliked the g3/g4/g5 fixes; the painting went back to 0.38.332 (no mortar/smoke change, smoke left alone)
and his own hand fixes (key on a Clock Soldier's back, the cut sword) were laid on, then ChatGPT polished each:
h1_key (crop h1_key.png -> h1_key_fixed.png), h2_sword (h2_sword.png -> h2_sword_fixed.png); tight "use" boxes in
boxes.json. g3_smoke and g5_sword were dropped from boxes.json.
- 2026-12-03 later: ChatGPT had also added a big key sticking out of the next soldier's shoulder (not wanted); h1_key's use
  box is now only the red back with the owner's small key ([1332,603,1360,638]). Rebuilt from v0.38.332 + his edits.

## h3_shield (owner 2026-12-06: "the shield is not showing behind the blade, it got cut in editing")
The h2_sword pass left the Clock Soldier's round shield cut flat where the blade crosses it. ChatGPT repainted the crop
(h3_shield_crop.png -> h3_shield_fixed.png) with the shield whole and the blade in front; only the shield and the blade
near it are laid in (boxes.json h3_shield "use"), `python3 tools/menu_fix_composite.py --onto h3_shield`.
