extends Node
## Main menu, the skirmish lobby, starting a match, and the end-of-match screen.

var version: String = ProjectSettings.get_setting("application/config/version", "dev")
var sfx: Sfx
var game: Game
var ui_layer: CanvasLayer
var menu: Control
var _went_fullscreen := false
var _backdrop: MenuBackdrop
var net_lobby: NetLobby                 # online: the room being set up or played (net/net_lobby.gd)

## The skirmish setup, remembered between sessions. A first-time player gets everything
## random: faction, map, the computer's plan, and colours that fit the map.
var lobby := {
	"map": "random_1v1",
	"slots": [
		{"who": "you", "faction": "random", "colour": Defs.COLOUR_FITS_MAP, "side": 0},
		{"who": "hard", "faction": "random", "colour": Defs.COLOUR_FITS_MAP, "side": 1, "strategy": "random"},
	],
}

const WHO := ["you", "easy", "normal", "hard", "brutal"]
const MAX_SLOTS := 8          # players in a skirmish (the 4v4 maps)
const WHO_LABEL := {"you": "YOU", "easy": "EASY AI", "normal": "NORMAL AI", "hard": "HARD AI", "brutal": "BRUTAL AI"}
const FACS := ["crown", "brood", "clockwork", "random"]

const HELP := {
	"BASICS": """Destroy every enemy building to win (the Brood has none: kill its Brood Mother).

Each faction builds its own economy. Every Town Hall or Clocktower allows only so many economy structures nearby, and every faction's land runs out in time, so expanding to a new hall spot (for the Brood, new ground for its Rootmaws) is how you grow, and the expansions are what you fight over.

Efficiency: over each of your economy buildings a small bar shows how well it's working right now, as a %: its workers against its full crew, times what's left of its base's reserve (soil, saltpetre, brass or spring life: 100% fresh; spent soil and brass pay nothing, spent saltpetre 15% and spring life 5%). Green is 80% or more, then yellow, then red. Select the building to see the breakdown.

Veterancy: every kill gives a unit +1% damage (up to +50%). A chevron over the unit shows its rank, for every faction: bronze from 15 kills, silver from 30, gold from 50. A fallen veteran's body shows its chevron too.

Area damage (canister, round shot, steam, spit blobs, storms, exploding powder) hurts your own units too: keep your men out of the blast.

Bodies: the fallen lie where they fell with the health they had in life (a rider's with his horse's) and rot away, slowly at first and twice as fast with every minute they lie: a Raptor about 1:20, a Musketeer 2 minutes, a Brute 3:30. ATTACK GROUND (Ctrl+A, then a spot, or hold and drag a line to share it out) sets every unit that can attack on them until another order: guns and mortars blast them, shooters shoot along the line, melee units and workers walk up and strike them (workers slowly). A body brought to 0 is torn up: the Brood can't harvest it and a Missionary can't raise it (your own too). Ordinary fire at enemies leaves the bodies alone.

Ghost sites: a placed building is a see-through ghost until it starts (Labourers begin, the crate lands). Anyone walks through it, it can't be attacked, and the enemy can't see it. When it starts, your units on it step aside; enemy units standing there block it, and after about 5 s it fails with all of its cost back ("Can't build there: the spot is blocked."). A Clockwork ghost whose Winder is no longer coming (sent elsewhere, stopped, killed, or it can't get there) goes too, all of its cost back; a Clockwork crate dropped on the way keeps its site.

Targets: units on their own (idle, holding, or on an attack-move) go for enemy fighters first, then other units (workers, Missionaries, wagons), then buildings; one hitting a building turns on an enemy unit that comes in reach. Walls and gates only when they're in the way.

High ground: units below a cliff can't see up onto it, and ramps are the only way up. Rivers can only be crossed at the fords.

Skirmish: up to four players. Each computer player has a PLAN (Balanced, Rush, Economy, Timing attack, Air rush or Extreme rush for the Brood, or Random). Give players the same TEAM number to make them allies. BRUTAL AI never stops, micro-manages every fight and cheats (+50% income).""",
	"CROWN": """CROWN: shot, shell and black powder.

Labourers work Farms (up to 8 each, each hoeing his own stretch of the crop rows): a farm ripens into a 380-gold harvest, about every 40 s with a full crew. The Powder Mill (up to 6 labourers) grinds saltpetre into black powder (musketeers, balloons and wagons cost some). Each Town Hall allows 2 Farms and 1 Powder Mill round it: each counts for its nearest Town Hall. The Horse Breeder is no economy building: it trains horses (HORSE: 40 gold, 15 s, no supply; RALLY sends them on) and unlocks Horsemen and researches the CAVALRY CHARGE (without it no horseman charges; with it, after about 2 s at the gallop the next sabre blow hits double, 2.2 times on light units, and throws the enemy back); build as many as you like, anywhere.

Horses: bought at a Horse Breeder (40 gold each). Horsemen, Cuirassiers and Dragoons (Barracks), Field Cannons, Mortars and Powder Wagons (Foundry) each need a horse, and one click trains both: a horse standing at the building (within 2 tiles) is his: it waits hitched beside the building, where it can't be hurt or taken, and he rides out on it; else a free one at a breeder is reserved for him (the top bar shows "Horses: 3 (1 reserved)"); else the nearest breeder trains one for him (40 gold more; without the gold the button says so). A Town Hall hauler (right-click Labourers onto the Town Hall; counter free/assigned over it) leads the horse from the breeder to the building by the leash (up to 4 at once) and hitches it; the Horseman (or Dragoon) gets on and rides to the rally point, the gun comes out with its horse. With no hauler free a Horseman walks to his horse himself, and a gun crewman comes out of the Foundry, leads the gun's horse back from the breeder on the leash and hitches it (a horse never walks to a building alone; the crewman can be killed on the way). Cancelling releases the reservation (a horse the breeder is training is kept, as a spare). Guns and wagons draw up to 4 horses: HARNESS adds one, each beyond the first +12% speed; RELEASE HORSE lets one go at a time; extra horses take a share of the blows and can be killed. Any man on foot (Labourers, Musketeers, Guardsmen, Officers) can LEAD up to 3 horses by the reins (or right-click a horse with Labourers); RELEASE lets them go. MOUNT (or right-click a horse with soldiers): a Labourer becomes a Messenger (a fast unarmed scout), a Musketeer a Dragoon, a Guardsman an Armoured Dragoon, a Missionary a Mounted Missionary (he gets off to bandage, and back on after, and to raise the fallen), an Officer a Horseman. DISMOUNT anywhere: the horse stands beside him, and a Horseman on foot is an Officer (pistol and sabre; only on foot does he reload the pistol). Dragoons can't fight in the saddle: told to attack they dismount (0.8 s), fire (reloading a third slower than a Musketeer), and get back on by themselves to move; HOLD keeps them on foot; their reload waits while they ride. A gun's RELEASE HORSE frees its horse: then it can't move (a gun still fires, a wagon still supplies) until you HARNESS one again. A horse left alone (nobody of yours within 2 tiles or leading it) is stolen by any enemy man who walks up to it; the Brood can only kill them. Horses heal by themselves and are never raised (a fallen rider gets up on foot; his horse stays a carcass). A horse seasons with every 100 tiles it covers ridden or in harness: up to 3 ranks, each +15% health and a richer carcass for the Brood. Loose horses: a rider killed by a single shot (musket, pistol, acid glob, a single zap) leaves his horse alive 4 times in 10, by a single sabre, bayonet or Clockwork blow 1 time in 4; never by the Brood's jaws or anything with splash or area (round shot, canister, shells, blasts, chain lightning, clouds, spells), nor if the horse was nearly dead. It bolts 5 to 7 tiles away from the fight and grazes there, belonging to nobody (an undyed saddle cloth): any man who can lead horses, of any side, takes it by walking up (or with LEAD, MOUNT or HARNESS); the Brood can kill it. The rider's body is only the man then; raised, he walks back to his loose horse if it's still close. A gun shot or cut to pieces gives each horse of its team the same chance; a Powder Wagon blows up with its horses.

Soil: each Town Hall's farmland holds 9,000 gold that its farms draw out harvest by harvest (shown as "Soil: %" on the hall and its farms). Spent soil turns the fields yellow-brown and they pay nothing (and a Farm with nobody working it grows nothing): expand, and a new Town Hall brings fresh land.

Saltpetre: each Town Hall's ground also holds 1,320 powder's worth of saltpetre for its Mill, about 11 minutes of a fully worked Mill (about 120 powder a minute; "saltpetre %" on the Mill and the hall). The Mill grinds less as it runs down, and 15% once it is spent (it never stops while worked: you can always shoot). A new Town Hall brings fresh saltpetre: build a Mill there for full strength.

Powder: each Musketeer carries 10 shots (20 with the Shot Pouch), each Cannon 8 and each Mortar 6 (the amber bar). A dry musketeer fights with the bayonet until it refills; a dry gun can't fire ("Out of powder!" over them). They refill within 3 tiles of a Powder Mill, Barracks or Town Hall (paid from the powder bank: 1 a shot, 10 for a full musketeer; an empty bank makes them wait), or of a Powder Wagon (Foundry): it carries 120 shots for the army, fills up near those buildings (1 powder a shot), and on SUPPLY the Town Hall's haulers run 30-shot kegs to it from the Mill. A wagon that's destroyed explodes (friends too), and so does a labourer killed with a keg: guard them.

Walls and gates (they need a Cottage): lay them in a line across your ramp (every main base sits on high ground with one way up); gates open for your side only. Gates turn to match the palisade they're placed in; R turns one by hand. Drag from one end to the other: the line runs straight or on an exact diagonal (one piece per cell, corner to corner). On a computer, Shift-click adds corners; letting go of Shift lays the whole path.

Two openings: Powder Mill first for armed Musketeers, or Horse Breeder first for a Horseman rush. You start with no powder. A Cottage unlocks the Barracks and the palisade; Musketeers and Officers need nothing more (powder buys their shots as they come out: 1 a shot, 10 a Musketeer; with none, or ARM WITH POWDER off, they come out with bayonet or sabre only), Horsemen a Horse Breeder (his horse comes in the same click). They shoot at range and stab with the bayonet by themselves when the enemy closes in (no button). Barracks: Musketeers and Horsemen, fast light cavalry with sabres; it only trains. Every soldier comes light or armoured: once the Armoury has researched Armour, the Barracks shows a second button for each, the Guardsman (an armoured Musketeer: +1 armour, +20 health) and the Cuirassier (an armoured Horseman: +1 armour, +30 health, a little slower), priced with the armour fee. Light soldiers take extra harm from what hits light men (canister), armoured ones from what hits armour (round shot).

Armoury (ADVANCED page, needs a Barracks): all the Crown's research. Armour (needs a Foundry); the locks one after another, Matchlock, Flintlock (needs a Foundry), Caplock (reload 10%, 20%, 30% faster); the Socket Bayonet (bayonet +6 damage, thrusts 15% faster); the Shot Pouch (20 shots instead of 10; recruits don't come with it); Prepared Charges (needs a Foundry: cannons and mortars reload 20% faster) and then the Gunner's Quadrant (they reach 1 tile further). Research goes into the production queue like a unit (CANCEL takes it back out, paid back); the next lock can be queued behind the one before. The guns' drills count for every unit at once. Armour, the locks and the bayonet only unlock an upgrade: each soldier is refitted one by one. Select soldiers and press ARMOUR, the best lock (they skip the ones between) or SOCKET BAYONET: each man who lacks it pays a small fee (Armour 12 gold + 4 powder a Musketeer, 30 gold a Horseman; Matchlock 8, Flintlock 12, Caplock 16 gold; Socket Bayonet 3, Shot Pouch 5) and walks to the nearest Barracks, Armoury or Powder Wagon to be fitted (2 s). Another order calls it off, paid back. AUTO REFIT on a Barracks, an Armoury or a Powder Wagon (glowing = on) refits idle soldiers within 3 tiles of it by itself. New Musketeers come out with the locks and the bayonet researched, the fees added to their price. A selected soldier's card lists his refits (Armour · Flintlock · Socket Bayonet).

The Marching Band (Armoury, needs a Barracks): three unarmed musicians, each trained on his own: the Drummer (movement speed), the Fifer (reload: muskets, pistols, cannons, mortars; not a man out of shots) and the Piper (melee damage). Each always gives your soldiers and guns within 5 tiles of him +5%, and his SOLO +30% for 8 s, then 45 s before he can solo again (a plain SOLO press: one musician; Ctrl: every selected one). The same instrument never adds up: under two drummers a soldier gets one drum. A Drummer, a Fifer and a Piper standing within each other's rings make a BAND: one gold ring round the three, +8% each and solos +40% for 10 s, one solo at a time, and they march side by side; SELECT BAND picks all three. Lone musicians of different instruments whose rings overlap play out of step: there only the stronger buff counts. Buffed soldiers show an icon and the percentage over their heads (Settings > BAND BUFF MARKS). Kill the musicians and the music stops.

Foundry: Field Cannons, Mortars, Powder Wagons and Observation Balloons: only a pilot aboard, they carry 4 Musketeers or Labourers. LOAD them (they walk under it and climb in; Musketeers shoot from the basket and refill from its 40-shot powder store), then UNLOAD anywhere, over cliffs too. Stopped within 2 tiles of a Powder Wagon, Mill, Barracks or Town Hall, the pilot hauls powder kegs up on a rope (RESTOCK flies it to one). Round shot flies over to where it's aimed, then ploughs through everyone in its line past that spot, your own men too: a selected cannon shows that stretch, red over your men (it holds fire on its own while they're there; canister never holds). The Mortar must DEPLOY to fire; it lobs shells over men and walls 5 to 11 tiles away that burst over a wide area (friends too).

Church: one Missionary, who bandages wounded soldiers back to full health and raises fallen Musketeers, Horsemen and Officers from their bodies by himself (6 s): back at half health under the cross for 30 s; fall again under the cross and he's gone for good. He goes to bodies first, the most worthwhile (dearer soldiers and veterans) and soonest lost, nearer ones before far ones, skipping any he can't reach in time; then the worst-hurt wounded by their worth. Two Missionaries never go for the same one. The Missionary can't be hurt unless he wanders near enemy buildings.""",
	"BROOD": """BROOD: swarm, swamp and hunger.

The Brood has no buildings, only creatures. The Brood Mother is its heart: kill her and that side is out. Only she lays eggs, walking or rooted: press BUILD (B) on her card and pick a creature. ROOT her for armour, less damage, healing and swamp round her; rooted she cannot attack, so get her up (UPROOT) to fight off a raid. GROW her, rooted, for more eggs and faster laying (stage 2, then stage 3).

Rooted creatures are the Brood's buildings: armour, a footprint on the ground like a building's, a rally point, and they do not attack; UPROOT gets one up to walk (and fight). A grub's BUILD (B) turns it into one of them where you pick, like placing a building: it walks there, pays and morphs in its cocoon.

Food: grubs carry food to the Mother from the Rootmaws, swamp lizards that root on fresh ground on your swamp and drink it (3,000 food in a circle 8 tiles round each; two circles may not overlap; her swamp holds 3 Rootmaws, each rooted Mound Turtle's 2, and gold marks show the best spots). The farther a Rootmaw is from her, the richer its food (up to two and a half times at 24 tiles or more): each trip pays more, it drinks its ground faster and it takes more grubs, so a far Rootmaw pays out its 3,000 sooner (and is harder to guard). UPROOT spills its food as a pile the grubs still collect; HAUL carries it, slowly, to new ground.

Supply and swamp: the Mother gives 16 supply and each ROOTED Mound Turtle 12 more, up to 200. A rooted turtle spreads swamp round it (a Rootmaw may root on any of your swamp, even far from home) and closes a ramp like a wall; rooted 15 tiles or more from her it makes her lay faster. Swamp heals and speeds the Brood.

The Sires: a grub becomes a Sire, the father of a line of warriors: the Tyrant Sire (Raptors, then Brutes at her stage 3), the Venom Sire (Spitters, then Mist Toads at stage 3) and the Storm Sire, a flyer, from her stage 2 (Hatchlings, little flyers that bite only flyers). Rooted beside her, each fertilises the eggs of his line in his nest; an egg he never reaches hatches as a grub. One of each at a time. From her stage 2 a young warrior MATURES into a Challenger (a Raptor into a Tyrant Challenger, a Spitter into a Venom Challenger); from her stage 3 a Hatchling into a Storm Challenger, a flyer that swoops on the ground too.

Spoils: grubs on HARVEST wrap the fallen, friend or foe, and carry them to the Mother (4 spoils for each point of a body's supply, plus 2 for each kill it made, up to 100; each harvest also gives her 1 veterancy: +1% laying, up to +50%); SACRIFICE (C) sends the selected creatures, grubs too, to her to be devoured: spoils for each (a Raptor 15, a grub 10), and eggs back by the egg (the young of one egg together give one egg, a Brute or a grub one each), at once if her clutch has room. Spoils pay for her stage 3, the Venom and Storm Sires and the big creatures.

The Mist Toad is a slow, fragile caster whose energy (faster on swamp) pays for FOG (F: a fog bank for 12 s; shots fired from or into it miss half the time, and units inside see 2 tiles) and TONGUE (T: marks one enemy for 3 s, they see the crosshair, then drags it to the Toad's feet, a flyer too; heavy engines like the Steam Walker, the Brood Mother and the Sires are only staggered). Hatchlings, two or three to an egg, are a fast flock that bites only flyers; a Storm Challenger swoops on flyers and the ground alike. Supply cap 200.

FOG and MIASMA (a green cloud that heals the Brood inside) are research at the Venom Sire, cheap and quick: a new Mist Toad has only TONGUE until then.""",
	"CLOCKWORK": """CLOCKWORK: gears, steam and lightning.

THE GEAR FIELD: every Clockwork building sits on a ring of ground gears that must mesh with your field. You pick its ring when you place it, and only then: SMALL GEAR or BIG GEAR (the G key, or the button on the card while placing; each kind remembers your last pick). A big ring costs 25 cogs more, takes 4 s longer to build and needs more room: it may not cut into another ring. It changes the building: a Cog Press takes up to 8 Winders for 10 cogs a second (small: 5 for 7.2), a Mainspring 6 Winders and stores 400 Tension (small: 3 and 200), a Ratchet Turret fires slow heavy screws, better against armour, and the Light Works, the Escapement and the Clock Aviary work slower (small: faster). The Heavy Works, where the Pendulums and the Spring Ballistas are assembled, always sits on a BIG ring (the heavy torque). Anything that costs Tension is made only at a building with a Mainspring in its gear network: Tension flows through every meshed ring, so the Mainspring may stand anywhere in your town (two Clocktowers whose networks touch share it). Those buildings stand on a brass floor plate, and a small spring mark over it shows that a Mainspring feeds it Tension (hover the mark to read it). Each Ratchet Turret claims a circle of ground 4 tiles round it: two turrets' circles may not overlap. The ` key, or GEAR VIEW on a Clockwork building's card, shows the whole network.

COGS AND TENSION: Winders wind the Cog Presses (2 per Clocktower) for COGS, the money: a press with nobody on it presses nothing, and each Winder adds the same share (up to 5 Winders, 7.2 cogs a second). They crank the Mainspring (1 per Clocktower) for TENSION, the second resource (up to 3 Winders, 2 a second). Winders also repair (repairs cost cogs) and go with the army.

WINDERS WITH THE ARMY: select Winders with your soldiers and move or attack, and they ESCORT the army: they follow behind it, wind and mend whoever needs it most, keep out of the fight and stay with it until another order. WIND UP (W) on a Winder's card does the same for the rest of the selection, or for the unit you tap next.

BUILDING: a Winder sent to build first fetches a crate from the nearest Clocktower and carries it to the site on his back (the site is a ghost until then). Set down, the crate unfolds into the frame and the building builds itself; its build time starts when the crate lands. If the Winder is killed or given another job on the way, he drops the crate: send any Winder onto it to carry it on (idle ones close by do it themselves). A crate on the ground can be smashed (40 hp), which cancels the building (all of its cost back). With no Clocktower, the Winder starts it by hand.

ENERGY: the batteries waiting at your Clocktowers and Boilers are your energy (top bar). Once you have an Engine Hall, Winders leave the last 6 for it. Steam Walkers (3), Tesla Carts (2), Stormcallers (2) and every STORM (2) spend it.

Brass and spring life: each Clocktower's ground holds 9,000 raw brass for its presses (about 10 minutes of two full presses; "Brass %" on the presses) and 1,320 SPRING LIFE for its Mainspring (about 11 minutes of a full Mainspring; "Spring life %"). Spent brass pays nothing. The Mainspring winds less as its spring life runs down; spent, it is FATIGUED (the spring has taken a set: it winds at 5%, still drives its rings and stores Tension). A new Clocktower brings fresh brass and spring life: expand.

Assembly Works: Wind-up Soldiers (3 an order, cheap spears that run on a spring: about 50 s away from a field and they run down until a Winder cranks them up), Threshers (saws that SPIN UP over 3 s of cutting, up to 160% damage, biting the enemies round their target; they burn their battery fast), and with a Boiler Bulwarks (BRACE, E: the tower shield takes the shots aimed at your units behind it; braced it can't move) and Arc Throwers (lightning balls, hit flyers; each throw drains their battery). Engine Hall (needs an Assembly Works and a Boiler): Steam Walkers, and with a Charging Pylon Tesla Carts, Stormcallers and Ornithopters.

Constructs run down away from a Clocktower, Spring Tower, Charging Pylon or deployed Tesla Cart. One that stays about 10 s by a Boiler or in a Pylon's or deployed Tesla Cart's field is OVERCHARGED (+15% damage) while it stays. Tesla Carts must deploy (3 s) to fire. Stormcallers cast a STORM that stuns everything inside it (no damage), your own units too; their charge only fills inside a field. Tesla Carts are mainly mobile power: their lightning jumps to one more enemy at 40%. The Steam Walker is the Clockwork's swarm-killer. Ornithopters on COURIER carry batteries to constructs that ran down; OVERLOAD dumps one into a construct for 12 s of extra speed and damage (then it's left at 25% charge). Supply cap 200.""",
	"CONTROLS": """COMPUTER
Left click selects (Shift adds, Ctrl-click or double-click picks every unit of that type on screen); left drag box-selects; right click commands (move, attack, work, rally). Mouse wheel zooms; screen edges, arrow keys or the middle button pan.
Line move: hold the right button and drag a line; your units spread out along it (with A first, they attack-move). On a phone: tap MOVE or ATTACK, then drag.
Shift-queued orders: hold Shift while giving an order (right click, MOVE, ATTACK, REPAIR, placing buildings or walls) and it goes after what the units are already doing, up to 16 orders. MOVE, ATTACK, REPAIR and placement stay open while Shift is held. Shift-placed buildings are built one after another in click order (each Brood site takes its own grub). A plain order clears the queue. Selected units show their queue as faint lines: green move, red attack, yellow build or work.
Every command button has a letter hotkey (hover for details): B build, A attack, M move, S stop, H hold, G work, E repair (right-click it: automatic repair, glowing), Ctrl+A attack ground (a spot, or hold and drag a line to share it out: every unit that can attack keeps attacking it until another order). The hotkey bar above the selection card: F1 idle workers, F2 army, F3 MAKE (every building that makes something), then groups 1-9 and 0: the number selects (twice: jumps to it), Ctrl+number sets the group to the selection, Shift+number adds the selection to it, Alt+number sets it and takes those units out of every other group (Shift+Alt+number adds them and takes them out) (to drop a unit: select the group, Shift+click it off, Ctrl+number again). F4-F9 jump to camera views (the tabs peeking above the bar); Shift+F4-F9 saves the current view. Pause/Break or F10 pauses and resumes the match. Tab scrolls a long command card (so do the mouse wheel and its scroll bar); every command's key works even when its button is scrolled out of view. Space jumps to the selection, Esc cancels. In a browser, Ctrl+1-8 and F5 may be taken by the browser: use the bar's buttons or Shift+click. Enter: chat (type, Enter sends, Esc cancels; the computer's "gg" can be answered with gg).
Tooltips: rest the mouse on a command button for its cost, time, supply, what's still missing (in red) and what it does; on a unit or building (yours or the enemy's), a resource or a quick button a little longer. Settings > TOOLTIPS switches them off.

MOBILE
Tap to select, double-tap for every unit of that type on screen. DRAG: BOX / PAN (top right) switches what a one-finger drag does. Tap the ground to move, an enemy to attack. The speech-bubble button (top right) opens QUICK CHAT: one tap sends GG, GL HF, THANKS, OOPS, WAIT or ATTACK?. Long-press to move without fighting. Two fingers pan, pinch zooms, tap the minimap to jump. IDLE / ARMY / MAKE and the groups 1-0 (the bar above the selection card) select quickly (MAKE: every building that makes something, to train from all of them). Groups: hold to save, tap to select. The camera tabs peeking above the bar: tap to jump to a saved view (an empty one saves this view), hold to save. Hold REPAIR for automatic repair (it glows); Tap a portrait in a group to keep only that kind.
The command card shows 12 buttons; when a selection has more, drag the card up and down with a finger to see the rest (a thin bar at its right edge shows where you are). Help: tap "?" (top right), then tap anything (a button, a unit or building, a resource) to see what it is instead of using it; the next touch puts the tooltip away. Settings > TOOLTIPS switches it off.

WATCHING COMPUTERS
With no "you" in the lobby the computers play and you watch. The VIEW button under the clock picks how: Free · all vision (you move the camera, no fog; the default), Free · a player's vision (you move the camera, under that player's fog of war), or Follow a player: the camera goes by itself to what that computer is doing (its fights first, staying with one until it's over, then its army on the attack, raiders at its base, a building it just placed, its army), under its fog, holding each sight a few seconds. Moving the camera yourself while following switches to Free with the same vision; pick Follow again to resume. On a computer, 0 is all vision and 1-4 follow that player. The view you pick stays for the next match you watch.

SPECTATOR PANELS
Watching computers or a replay, a column down the right has three panels, each opened and closed by its title and each with its own player list (All players or one player), apart from VIEW and from each other: PRODUCTION (what each player is making, with progress bars), ARMY & STRUCTURES (each player's army value, supply, resources, its units with counts, army and workers apart, and its buildings, the ones going up dimmer with a bar) and AI STORY (each computer's plan at the start and its decisions with their reasons, newest first: attacks, expansions, defence, tech, walls, raids; big decisions bright, details dim; the mouse wheel or a tap pages back). The narrator reads the big decisions out loud with your system's voice; the speaker on the AI STORY panel or the N key mutes it, and Settings > SOUND has its volume and speed. Without a voice for your language the story is text only. None of this exists in a match you play.

WATCHING ONLINE
In a friend's room pick SPECTATOR in your FACTION list, or press WATCH instead of JOIN (it also joins a match already under way): you leave the players' seats and are listed apart, under SPECTATORS (up to 4; they don't count as players). In the match you see every side with VIEW, PRODUCTION and ARMY & STRUCTURES, give no orders, and chat with the other spectators only, unless the host turns on SPECTATORS TALK TO PLAYERS. A spectator leaving changes nothing for the players. After the end you get the host's whole replay, as the players do.

GEAR VIEW (the Clockwork): the ` key (left of 1) shows the whole gear network: the drivers, how well every ring works, the Mainsprings (dashed) and the turret circles. On a phone, tap GEAR VIEW on any Clockwork building's card.""",
	"MAP EDITOR": MapEditor.HELP_TEXT,
	"REPLAYS": """Every match is recorded: a skirmish, a match you watch, and online. A replay is not a video: it keeps what was on the map a few times a second, so you can move the camera anywhere, select units and buildings to read their health and orders, look through any player's fog, and watch at any speed.

Online, the host's game records every side. When the match ends the host sends the whole replay to each friend; until it arrives (or if you leave early) you keep your own, marked YOUR VIEW ONLY: what your side saw.

REPLAYS on the main menu lists them, newest first: WATCH, KEEP (kept ones are never deleted), EXPORT (a file to send or keep), DELETE, and IMPORT for a file a friend sent you. The newest 30 that are not kept stay; Settings > REPLAYS KEPT changes the number.

WATCHING: play and pause, half speed to 8x, and the timeline to jump to any moment. FOG switches between everything and one player's view; CAMERA follows the camera of the player who recorded it. Select anything to see its card. On a computer: Space pauses, + and - change the speed, Home goes back to the start. A replay from another version of the game still plays, but some things may look different.""",
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiStyle.install()
	add_child(Music.new())
	add_child(TickPace.new())          # (WHEN THE GAME IS BUSY: how many ticks a frame may run; perf-late-game)
	sfx = Sfx.new()
	add_child(sfx)
	var cursors := Cursors.new()       # the mouse cursor (computer only)
	cursors.main = self
	add_child(cursors)
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)
	_make_rotate_overlay()
	Settings.load_all()
	PerfMode.apply_render(get_tree())     # (RENDER RESOLUTION: perf-phone)
	if not OS.has_feature("web"):
		Settings.apply_window()       # (the desktop program starts full screen if it was left so; a browser needs a click)
	_load_lobby()
	Identity.boot(self)               # (the Steam build: Steam starts here; without GodotSteam nothing happens)
	Achievements.push_to_steam()      # (the Steam build: unlocks made offline are told to Steam now)
	if OS.has_feature("web"):
		# F11 is the browser's: stop the engine swallowing it (it then did nothing in the game tab).
		JavaScriptBridge.eval("""
			['keydown', 'keyup'].forEach(function(t) {
				window.addEventListener(t, function(e) {
					if (e.key === 'F11' || e.keyCode === 122) e.stopImmediatePropagation();
				}, true);
			});
		""", true)
	var crash := _crash_report()
	_mark_running("menu")
	if Settings.device == "":
		show_device()
	elif crash != "":
		show_crash(crash)
	else:
		show_menu()


# ------------------------------------------------------------------ screens

## A fresh full-screen menu page over the animated backdrop.
func _page() -> Control:
	_clear_ui()
	_match_settings = false
	_match_overlay = null
	_esc_button = null
	_backdrop = MenuBackdrop.new()
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(_backdrop)
	menu = Control.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if OS.has_feature("web") and Settings.pc():
		menu.offset_bottom = -30      # room under the buttons for the F11 line (_update_f11_hint)
	menu.theme = UiStyle.theme()
	ui_layer.add_child(menu)
	return menu


## First start (or from the menu): computer or phone? They play differently.
func show_device() -> void:
	var root := _page()
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(c)
	var p := PanelContainer.new()
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	p.add_child(v)
	v.add_child(UiStyle.heading(GameName.heading(), GameName.heading_size(54), UiStyle.TRIM))
	v.add_child(UiStyle.text("Where are you playing?", 26, UiStyle.TEXT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	v.add_child(row)
	for opt in [["pc", "COMPUTER", "Mouse and keyboard.\nClick, drag to select, right-click\nto command, letter hotkeys."],
			["mobile", "MOBILE", "Touch.\nTap, drag, pinch to zoom.\nPlayed with the phone sideways."]]:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 8)
		var dev: String = opt[0]
		var b := _button(opt[1], func() -> void:
			Settings.set_device(dev)
			show_menu())
		b.custom_minimum_size = Vector2(250, 96)
		b.add_theme_font_override("font", UiStyle.title_font())
		b.add_theme_font_size_override("font_size", 28)
		if Settings.device == dev:
			UiStyle.chosen(b)
		col.add_child(b)
		col.add_child(UiStyle.text(opt[2], 16, UiStyle.MUTED))
		row.add_child(col)
	if Settings.phone_hw():
		# (perf-phone: the owner's phone was set to COMPUTER; what the hardware is now shows in the match log either way)
		v.add_child(UiStyle.text("This is a phone or tablet: MOBILE is made for it.", 16, UiStyle.TRIM))
	v.add_child(UiStyle.text("You can change this later in Settings.", 15, Color(1, 1, 1, 0.4)))
	_corner_flags(root, show_device)


# ------------------------------------------------------------------ crash report
## While the game runs, user://running.txt says so (and what it was doing); it goes when the
## app is closed or sent to the background. If it's still there at start, the last session
## died (the phone killed the app, or the engine crashed): the report is the end of that
## session's engine log (Godot keeps the last few in user://logs), ready to copy.
const RUNNING := "user://running.txt"

## On the web the marker lives in the page's localStorage instead (key WEB_RUNNING): the browser
## sends no close notification when a tab is closed, reloaded or swiped away, and user:// is
## IndexedDB, written later in the background, so a file removed while the page goes away may
## never be removed. web_marker_js() removes it when the page is hidden or left (pagehide,
## visibilitychange), puts it back when the page shows again, and keeps it when the engine died
## (a WebAssembly abort), so real crashes are still reported.
const WEB_RUNNING := "holdfast_running"

static func web_marker_js() -> String:
	return """
		(function () {
			if (window.hfMarkerHooks) return;
			window.hfMarkerHooks = true;
			var K = '%s';
			function dead(m) { return /Aborted|RuntimeError|unreachable|out of bounds|out of memory/i.test(String(m || '')); }
			window.addEventListener('error', function (e) { if (dead(e.message) || (e.error && dead(e.error))) window.hfCrashed = true; });
			window.addEventListener('unhandledrejection', function (e) { if (dead(e.reason)) window.hfCrashed = true; });
			function away() {
				if (window.hfCrashed) return;
				try { var v = localStorage.getItem(K); if (v !== null) window.hfMark = v; localStorage.removeItem(K); } catch (x) {}
			}
			window.addEventListener('pagehide', away);
			window.addEventListener('beforeunload', away);
			document.addEventListener('visibilitychange', function () {
				if (document.visibilityState === 'hidden') away();
				else if (window.hfMark) { try { localStorage.setItem(K, window.hfMark); } catch (x) {} }
			});
		})();
	""" % WEB_RUNNING


func _mark_running(what: String) -> void:
	if OS.has_feature("web"):
		var line := "v%s  %s  %s" % [version, Time.get_datetime_string_from_system(), what]
		JavaScriptBridge.eval("try { window.hfMark = %s; localStorage.setItem('%s', window.hfMark); } catch (x) {}" % [JSON.stringify(line), WEB_RUNNING], true)
		print("[session] v%s %s" % [version, what])
		return
	var f := FileAccess.open(RUNNING, FileAccess.WRITE)
	if f:
		f.store_string("v%s  %s  %s\n" % [version, Time.get_datetime_string_from_system(), what])
		f.close()
	print("[session] v%s %s" % [version, what])


func _crash_report() -> String:
	var what := ""
	if OS.has_feature("web"):
		# a user://running.txt left by a web build before 0.14.64 is not a crash (nothing removed it)
		if FileAccess.file_exists(RUNNING):
			DirAccess.remove_absolute(RUNNING)
		JavaScriptBridge.eval(web_marker_js(), true)
		var v: Variant = JavaScriptBridge.eval("(function () { try { var v = localStorage.getItem('%s'); localStorage.removeItem('%s'); return v === null ? '' : v; } catch (x) { return ''; } })()" % [WEB_RUNNING, WEB_RUNNING], true)
		what = str(v).strip_edges() if v != null else ""
		if what == "":
			return ""
	else:
		if not FileAccess.file_exists(RUNNING):
			return ""
		what = FileAccess.get_file_as_string(RUNNING).strip_edges()
		DirAccess.remove_absolute(RUNNING)
	# the previous session's engine log: the newest of the rotated ones (this session's is godot.log)
	var logs := Array(DirAccess.get_files_at("user://logs")) if DirAccess.dir_exists_absolute("user://logs") else []
	logs = logs.filter(func(f: String) -> bool: return f.begins_with("godot") and f.ends_with(".log") and f != "godot.log")
	logs.sort()
	var tail := "(no engine log was kept)"
	if not logs.is_empty():
		var lines := FileAccess.get_file_as_string("user://logs/" + String(logs[-1])).strip_edges().split("\n")
		tail = "\n".join(lines.slice(maxi(0, lines.size() - 60)))
	return GameName.title() + " crash report (v%s, %s)\nDevice: %s, %s\nThe last session was doing: %s\n--- end of its engine log ---\n%s" % [
		version, Time.get_datetime_string_from_system(), OS.get_name(), OS.get_model_name(), what, tail]


func show_crash(report: String) -> void:
	var root := _page()
	# on a panel like the other pages (the text sat straight on the busy backdrop, hard to read)
	var pan := PanelContainer.new()
	pan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pan.offset_left = 24
	pan.offset_right = -24
	pan.offset_top = 12
	pan.offset_bottom = -12
	root.add_child(pan)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pan.add_child(v)
	v.add_child(UiStyle.heading("THE GAME CLOSED UNEXPECTEDLY", 34, UiStyle.TRIM))
	# (the autosave's sentence only when there is a match to continue: a campaign mission or the menus are never saved,
	# and a phone shutting the game mid-mission promised a CONTINUE that wasn't there; playtest-campaign-clock)
	var sv := SaveGame.peek()
	var can_go_on: bool = not sv.is_empty() and not SaveGame.old_brood(sv) and sv.get("version", "") == version
	var why := UiStyle.text(Loc.t("Last time the game didn't close normally (a crash, or the phone shut it). COPY the report and paste it to the developer.")
			+ (" " + Loc.t("Your match was autosaved: CONTINUE is on the menu.") if can_go_on else "")
			+ (" " + Loc.t("Your mission was saved: CONTINUE is on its card in the CAMPAIGN.") if MissionSave.newest_auto() != "" else ""), 17, UiStyle.MUTED)
	why.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # one long line ran off a phone's screen
	v.add_child(why)
	var box := TextEdit.new()
	box.text = report
	box.editable = false
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_font_size_override("font_size", 13)
	box.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	v.add_child(box)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var copy := _button("COPY REPORT", func() -> void: pass)
	UiStyle.primary(copy)
	copy.custom_minimum_size = Vector2(260, 56)
	copy.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(report)
		copy.text = "COPIED!")
	row.add_child(copy)
	var ok := _button("MENU", func() -> void: show_menu())
	ok.custom_minimum_size = Vector2(200, 56)
	row.add_child(ok)


## THE MAIN MENU (the owner's drawn layout, 2026-10-31): the painting covers the whole screen; the title on ONE line
## in a box at the top-left (x 0.5%..53%, y 0.5%..9.5% of the screen) and under it a grid of buttons, 4 to a row, in
## the painting's empty top-left sky.
## GROUPS (the owner 2026-12-03: "offline and online doesnt make sense, you can play tournaments offline and campaign
## online"; few buttons on the first page, everything at most two taps away; docs/menu_groups.md):
##   the top level   PLAY (primary)  MULTIPLAYER  EXTRAS  SETTINGS  EXIT (not on the web)
##   PLAY opens      CONTINUE (with a save, first)  TUTORIAL  CAMPAIGN ›  SKIRMISH (primary)  WORLD WAR ›  TOURNAMENTS / BACK
##   CAMPAIGN ›      PLAY ALONE (primary)  HOST WITH A FRIEND (the campaign in friend mode: CampaignMenu.friend)
##                   JOIN A FRIEND (the rooms page) / BACK (to PLAY)
##   WORLD WAR ›     ON THIS DEVICE (primary; hot-seat too)  ONLINE (friends on other devices: WWOnline, WWNet) / BACK
##   MULTIPLAYER     RANKED (greyed, "Coming soon", until this device can sign in: Identity.available())  UNRANKED (the
##                   rooms page: host a room, join by code; links to the campaign together and online tournaments) / BACK
##   EXTRAS          REPLAYS  EDITOR  ACHIEVEMENTS / BACK
## A group's BACK, Esc, the phone's and the browser's back go up a level; a page opened from a group comes back to that
## group (menu_group), a match ends on the top level. HOW TO PLAY is on the TUTORIAL page, MATCH LOGS on REPLAYS.
## The grid never covers the cross: the cells over it (menu_keepout) are skipped and the buttons flow round it.
## The grid's slot ids by group, in reading order (a slot with no button this time takes no cell).
const MENU_GROUPS := {
	"": ["g_play", "g_multi", "g_extras", "settings", "exit"],
	"play": ["continue", "tutorial", "g_camp", "skirmish", "g_ww", "tournament", "back"],
	"multi": ["ranked", "online", "back"],
	"extras": ["replays", "editor", "achievements", "back"],
	# (the owner 10:56: "Play > campaign, the normal solo play but also a play online, same with world war")
	"camp": ["campaign", "camp_host", "camp_join", "back"],
	"ww": ["worldwar", "ww_online", "back"],
}
## A group's BACK goes to its parent; the button that opened a group takes the focus there (keyboard).
## The green button's first choice in each group, before the player has pressed anything there.
const MENU_SUGGESTED := {"": "g_play", "play": "skirmish", "camp": "campaign", "ww": "worldwar"}
## Never remembered as the green button (BACK and EXIT stay red; CONTINUE, when there is a match to go back to, is the green one itself).
const MENU_NOT_REMEMBERED := ["back", "exit", "continue"]
const MENU_PARENT := {"play": "", "multi": "", "extras": "", "camp": "play", "ww": "play"}
const MENU_OPENER := {"play": "g_play", "multi": "g_multi", "extras": "g_extras", "camp": "g_camp", "ww": "g_ww"}
## The group shown ("" = the top level; "play", "multi", "extras").
var menu_group := ""
## THE CROSS in the menu painting (assets/menu/battle.jpg, 1672 x 941): the gold processional cross from its top to the
## bearer's hand, with its glow, in the picture's pixels (measured for menu-groups). No button may cover it.
const MENU_PAINT := Vector2(1672, 941)
const MENU_CROSS := Rect2(150, 305, 140, 240)
const MENU_COLS := 4
## Fractions of the screen (the owner's mock-up, 1455 x 819): button size, first column / row, the gaps.
## (Four columns since the TUTORIAL; 10.5% wide again since the scheme of 2026-12-03, so MULTIPLAYER, TOURNAMENTS and
## ACHIEVEMENTS read at a proper size: fewer buttons a page, the grid still clear of the cross.)
const MENU_BTN := Vector2(0.105, 0.085)
const MENU_ORIGIN := Vector2(0.007, 0.115)
const MENU_GAP := Vector2(0.008, 0.0225)
const MENU_TITLE := Rect2(0.005, 0.005, 0.525, 0.09)
## In a group the title keeps this share of the room above the grid, the group's name the rest (_layout_menu).
const MENU_HEAD_SPLIT := 0.58
## The smallest a menu button may be (a phone: a thumb's size; the grid grows down and right to keep it).
## (Four columns since the TUTORIAL, 0.30: a little narrower than the three were, 120 and 150, so the grid still fits
## the sky at 1280 wide on a computer and stays compact on a phone; every label shrinks to fit: _fit_button_font.)
const MENU_MIN_PC := Vector2(100, 48)
const MENU_MIN_MOBILE := Vector2(135, 62)
## The grid's buttons by slot id (only the slots that have one this time).
var menu_buttons := {}
var _menu_grid: Control
## The button Esc / the phone's back / the browser's back presses on this page (null: none, e.g. the main menu).
var _esc_button: Button
var _menu_title: Label
## The open group's name over its buttons ("PLAY", "PLAY › CAMPAIGN"; the owner 2026-12-06: "it would be interesting
## if we got the name of the menu we are in"). None on the top level.
var _menu_head: Label
var _menu_note: Label
## A browser: no EXIT (tools/test_menu_grid.gd sets it to check that).
var menu_web := OS.has_feature("web")


func show_menu() -> void:
	sandbox_lobby = false        # (the main menu's SKIRMISH is never the sandbox)
	tour_game = {}               # (a tournament's game is only one started from its page: docs/tournament.md)
	if Music.me:
		Music.me.menu()
	var root := _page()
	var pc := Settings.pc()
	_backdrop.sky = true          # (the painting over the whole screen, darkened a little behind the grid)
	_set_back(null)
	# the title, one line, outlined and shadowed so it reads on the clouds (its size fits its box: _layout_menu)
	var title := UiStyle.heading(GameName.heading(), 40, UiStyle.TRIM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 0.9))
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	title.add_theme_constant_override("shadow_offset_x", 2)
	title.add_theme_constant_override("shadow_offset_y", 4)
	title.add_theme_constant_override("shadow_outline_size", 10)
	root.add_child(title)
	_menu_title = title
	_menu_head = null
	if menu_group != "":
		var head := UiStyle.heading(menu_heading(menu_group), 28, UiStyle.TRIM)
		head.name = "MenuHeading"
		head.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED     # (already translated: menu_heading)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_theme_constant_override("outline_size", 6)
		head.add_theme_color_override("font_outline_color", Color(0.05, 0.04, 0.03, 0.9))
		head.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
		head.add_theme_constant_override("shadow_offset_x", 2)
		head.add_theme_constant_override("shadow_offset_y", 3)
		head.add_theme_constant_override("shadow_outline_size", 8)
		root.add_child(head)
		_menu_head = head
	_menu_grid = Control.new()
	_menu_grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_menu_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_menu_grid)
	menu_buttons = {}
	var save := SaveGame.peek()
	_menu_note = null
	if not save.is_empty() and SaveGame.old_brood(save):
		# (a match kept from before 0.18.0 with the old Brood in it: it can't go on; said once, plainly, under the grid)
		var old := UiStyle.text(Loc.t("Your saved match can't be continued.") + " " + Loc.t(Defs.OLD_BROOD_NOTE), 15, Color(1, 0.85, 0.6), HORIZONTAL_ALIGNMENT_LEFT)
		old.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		old.add_theme_constant_override("outline_size", 5)
		old.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		root.add_child(old)
		_menu_note = old
	if not MENU_GROUPS.has(menu_group):
		menu_group = ""
	# THE GREEN BUTTON (owner 2026-12-06): the suggested choice at first, then the last one pressed in this group
	var green := String(Settings.menu_last.get(menu_group, MENU_SUGGESTED.get(menu_group, "")))
	for id in MENU_GROUPS[menu_group]:
		var b := _menu_button(id, save, pc)
		if b != null:
			menu_buttons[id] = b
			_menu_grid.add_child(b)
			if id in MENU_NOT_REMEMBERED or b.disabled:
				continue
			if id == green and not menu_buttons.has("continue"):
				UiStyle.primary(b)
			var grp := menu_group
			b.pressed.connect(func() -> void:
				Settings.menu_last[grp] = id
				Settings.save_all(), CONNECT_ONE_SHOT)
	if menu_group != "":
		_set_back(menu_buttons.get("back"))      # (Esc / the phone's back / the browser's back: up to the top level)
	if _menu_kbd:
		# (opened with the keyboard: the first button has the focus, so the arrows and Enter go on working)
		_menu_kbd = false
		var first: Button = null
		for fid in MENU_GROUPS[menu_group]:       # (the first slot that has a button: CONTINUE is only there with a save)
			if menu_buttons.has(fid):
				first = menu_buttons[fid]
				break
		if menu_buttons.has(_menu_from):
			first = menu_buttons[_menu_from]
		if first != null:
			first.grab_focus.call_deferred()
	# top-right: the flags, small
	# A NEW VERSION (the Windows program and the Android app; scripts/update_check.gd): asked once a run, the box comes
	# up when the answer is in
	# (the answer may come after this page was rebuilt (a resize, the language, a group opened): it goes on the main
	# menu shown THEN, else it waits for the next time the menu is shown)
	_main_page = root
	if UpdateCheck.show_box(version):
		_update_box(root)
	else:
		UpdateCheck.ask(self, update_answer)
	# THE LANGUAGE PICKER (the owner, 2026-12-04): one drop-down box with the chosen language's flag
	var flags := LangPicker.make(show_menu, Vector2(30, 20) if pc else Vector2(40, 27))
	flags.name = "LangPicker"
	flags.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE)
	flags.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	flags.offset_right = -14
	flags.offset_left = -14 - flags.custom_minimum_size.x
	flags.offset_top = 12
	root.add_child(flags)
	# bottom-right corner (the owner, 2026-10-31): "Version X" (a click opens the patch notes) and the AI credit;
	# (the owner, 2026-11-14) his studio's logo beside them and "Made by Salgarellius Catholic Games with the help of AI"
	var corner := HBoxContainer.new()
	corner.add_theme_constant_override("separation", 10)
	corner.alignment = BoxContainer.ALIGNMENT_END
	corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -12
	corner.offset_bottom = -6
	corner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(corner)
	var foot := VBoxContainer.new()
	foot.add_theme_constant_override("separation", 0)
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.size_flags_vertical = Control.SIZE_SHRINK_END
	corner.add_child(foot)
	var logo_tex: Texture2D = load("res://assets/ui/logo_salgarellius.png")
	if logo_tex != null:
		var logo := TextureRect.new()
		logo.texture = logo_tex
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var lh := 96.0 if pc else 110.0
		logo.custom_minimum_size = Vector2(lh * logo_tex.get_width() / float(logo_tex.get_height()), lh)
		logo.size_flags_vertical = Control.SIZE_SHRINK_END
		logo.modulate = Color(1, 1, 1, 0.92)
		logo.mouse_filter = Control.MOUSE_FILTER_STOP          # (the owner, 2026-11-21: a click shows it big, with the Discord)
		logo.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		logo.tooltip_text = "Salgarellius Catholic Games"
		logo.gui_input.connect(func(ev: InputEvent) -> void:
			if _is_click(ev):
				_studio_box(root))
		corner.add_child(logo)
	var fs := 13 if pc else 15
	var ver := Button.new()
	ver.flat = true
	ver.focus_mode = Control.FOCUS_NONE
	ver.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ver.text = (Loc.t("Version %s") % version) + "  ·  " + (Loc.t("playing on computer") if pc else Loc.t("playing on mobile"))
	ver.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ver.tooltip_text = Loc.t("PATCH NOTES")
	ver.add_theme_font_size_override("font_size", fs)
	ver.add_theme_color_override("font_color", Color(1, 0.96, 0.85, 0.9))
	ver.add_theme_color_override("font_hover_color", UiStyle.TRIM)
	ver.add_theme_color_override("font_pressed_color", UiStyle.TRIM)
	ver.add_theme_constant_override("outline_size", 4)
	ver.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	for st in ["normal", "hover", "pressed", "focus"]:
		ver.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	ver.pressed.connect(func() -> void: show_patch_notes(true))
	foot.add_child(ver)
	var ai := UiStyle.text(Loc.t("Made by Salgarellius Catholic Games with the help of AI"), fs - 1, Color(1, 0.96, 0.85, 0.75), HORIZONTAL_ALIGNMENT_RIGHT)
	ai.add_theme_constant_override("outline_size", 4)
	ai.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	ai.mouse_filter = Control.MOUSE_FILTER_STOP
	ai.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ai.gui_input.connect(func(ev: InputEvent) -> void:
		if _is_click(ev):
			_studio_box(root))
	foot.add_child(ai)
	_menu_grid.resized.connect(_layout_menu)
	_layout_menu()


## The main menu's tooltips (the owner 2026-11-28: "make tooltips for everything in the main menu, the buttons").
const MENU_TIPS := {
	"g_play": "Every way to play: go on with your match, the tutorial, the campaign, skirmish, the world war and tournaments.",
	"g_multi": "Play other people over the internet: ranked matches, or a friendly room you host or join by its code.",
	"g_extras": "Your replays, the map editor and the achievements.",
	"ranked": "Ranked matches on our servers, with a ladder and seasons. Coming soon.",
	"back": "Back a page.",
	"g_camp": "The story told by the King: play it alone, or with a friend online (co-op or versus).",
	"g_ww": "A war over the whole world map, season by season: on this device (alone or taking turns), or online.",
	"camp_host": "Pick a mission and host it online: your friend joins with the room code, on your side (co-op) or against you (versus).",
	"camp_join": "Join a friend's campaign room with the code they give you.",
	"ww_online": "The world war with friends on other devices: host a war and tell them its code, or join a friend's.",
	"tutorial": "Learn to play step by step: the basics, then each faction (the Crown, the Clockwork, the Brood), then an easy practice game.",
	"campaign": "The story told by the King: missions on three storylines, played alone, with a friend, or against a friend from the other side. Choices carry forward.",
	"skirmish": "A single match on any map against the computer or with computer allies: up to four players, any factions, any level from EASY to BRUTAL.",
	"online": "Friendly rooms: host one and send its code, or join a friend's. Skirmish, co-op and versus, spectators.",
	"help": "How the game works: the controls, the three factions and their economies, the units and buildings, and the keys.",
	"replays": "Watch your recorded matches again, at any speed, from any side.",
	"editor": "Make your own maps: the ground, the high ground and ramps, water, the start spots and the resources. Play them in skirmish.",
	"continue": "Go on with the match you left: same map, same factions, from where it was saved.",
	"settings": "Sound, music, the screen, the interface size, tooltips, the language, the controls and the keys.",
	"worldwar": "A war over the whole world map, season by season: march your armies over 60 regions, build, and fight every battle yourself or let it be resolved.",
	"tournament": "Run a whole tournament: brackets, best-of series, map bans, faction rules. Online by code, offline with results by hand, or all computer players.",
	"exit": "Quit the game. It asks first.",
	"achievements": "The 29 achievements: hard feats in the campaign, against the computer, in the world war and online, with your progress.",
}


## One slot's button (null: the slot stays empty this time).
func _menu_button(id: String, save: Dictionary, pc: bool) -> Button:
	var b: Button
	match id:
		"g_play":
			b = _button("PLAY", func() -> void: _menu_enter("play"))
			# ("PLAY" alone is the music player's / replay's PLAY in the other languages (TOCAR, 播放): the menu's has its own
			# key, more-languages)
			if Loc.lang != "en":
				b.text = Loc.t("PLAY THE GAME")
			b.set_meta("fs", 24 if pc else 26)
		"g_multi":
			b = _button("MULTIPLAYER", func() -> void: _menu_enter("multi"))
		"g_extras":
			b = _button("EXTRAS", func() -> void: _menu_enter("extras"))
		"ranked":
			b = _button("RANKED", func() -> void: show_ranked())
			if not Identity.available():
				# (the ladder isn't live yet: greyed, with a small second line saying so)
				b.text = Loc.t("RANKED") + "\n" + Loc.t("Coming soon")
				b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
				b.disabled = true
				b.set_meta("fs", 17 if pc else 19)
		"back":
			b = _button("BACK", func() -> void: _menu_enter(String(MENU_PARENT.get(menu_group, ""))))
		"g_camp":
			b = _button("CAMPAIGN", func() -> void: _menu_enter("camp"))
		"g_ww":
			b = _button("WORLD WAR", func() -> void: _menu_enter("ww"))
		"camp_host":
			b = _button("HOST WITH A FRIEND", func() -> void:
				CampaignMenu.friend = true
				show_campaign_slots())
		"camp_join":
			b = _button("JOIN A FRIEND", func() -> void: show_online())
		"ww_online":
			b = _button("ONLINE", func() -> void: WWOnline.open_page(self))      # (the world war with friends: scripts/worldwar/ww_net.gd, docs/ww_online.md)
		"tutorial":
			b = _button("TUTORIAL", func() -> void: show_tutorial())
		"campaign":
			b = _button("PLAY ALONE", func() -> void:
				CampaignMenu.friend = false
				show_campaign_slots())
		"skirmish":
			b = _button("SKIRMISH", func() -> void: show_skirmish())
			b.set_meta("fs", 24 if pc else 26)
		"online":
			b = _button("UNRANKED", func() -> void: show_online())
		"help":
			b = _button("HOW TO PLAY", func() -> void: show_help())
		"replays":
			b = _button("REPLAYS", func() -> void: show_replays())
		"editor":
			b = _button("EDITOR", func() -> void: show_editor_menu())
		"continue":
			if save.is_empty() or SaveGame.old_brood(save) or save.get("version", "") != version:
				return null
			b = _button("CONTINUE", func() -> void:
				var cfg: Dictionary = save["cfg"].duplicate(true)
				cfg["resume"] = save
				start(cfg))
			# CONTINUE with the factions and the time on a smaller second line
			var facs: Array = []
			for sl in save["cfg"]["slots"]:
				facs.append(Loc.t(Defs.base_faction(String(sl["faction"])).capitalize()))
			var secs := int(save["clock"])
			b.text = Loc.t("CONTINUE  (%s, %d:%02d)") % [Loc.t(" vs ").join(facs), secs / 60, secs % 60]
			b.text = b.text.replace("  (", "\n(")
			b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			UiStyle.primary(b)      # (green: a match to go back to is what PLAY offers first, owner 2026-12-06)
			b.add_theme_font_override("font", UiStyle.bold_font())
			b.set_meta("fs", 15 if pc else 17)
		"settings":
			b = _button("SETTINGS", func() -> void: show_settings())
		"achievements":
			b = _button("ACHIEVEMENTS", func() -> void: show_achievements())
		"worldwar":
			b = _button("ON THIS DEVICE", func() -> void: WWPage.show_setup(self))      # (the world war mode: scripts/worldwar/)
		"tournament":
			b = _button("TOURNAMENTS", func() -> void: TournamentPage.show_home(self))      # (scripts/tournament/, docs/tournament.md)
		"exit":
			if menu_web:
				return null       # (a browser tab can't be quit: the slot stays empty)
			b = _button("EXIT", func() -> void:
				ask("Quit the game?", "YES, QUIT", func() -> void: quit_game()))      # (asked first: player-comforts)
	if b == null:
		return null       # (an unknown slot id: nothing to make)
	if MENU_TIPS.has(id):
		b.tooltip_text = Loc.t(MENU_TIPS[id])
	b.name = "Menu_" + id
	b.clip_text = false
	return b


## Opened with the keyboard (Enter / Space on a focused button, Esc): the next level's first button takes the focus.
var _menu_kbd := false
## Was the last press a key or a pad button (not a click or a touch)? (_input)
var _last_kbd := false
## The group just left (BACK): its button takes the focus on the top level.
var _menu_from := ""


## Show a group of the main menu ("" = the top level).
func _menu_enter(group: String) -> void:
	_menu_kbd = _last_kbd
	_menu_from = String(MENU_OPENER.get(menu_group, "")) if MENU_PARENT.has(menu_group) and group == MENU_PARENT[menu_group] else ""
	menu_group = group
	show_menu()


## A group's name as its heading shows it, translated: its parents first ("PLAY › CAMPAIGN"). The words are the
## buttons' own that opened it (PLAY is "PLAY THE GAME" in the other languages, as on its button).
func menu_heading(group: String) -> String:
	var names := {"play": "PLAY THE GAME", "multi": "MULTIPLAYER", "extras": "EXTRAS", "camp": "CAMPAIGN", "ww": "WORLD WAR"}
	if not names.has(group):
		return ""
	var own := "PLAY" if group == "play" and Loc.lang == "en" else Loc.t(names[group])
	var parent := String(MENU_PARENT.get(group, ""))
	return own if parent == "" else menu_heading(parent) + "  ›  " + own


## The main menu's button `id` on screen, its group opened first (tests and playtest drivers: the buttons of
## PLAY, MULTIPLAYER and EXTRAS are a level down). Null when there is no such button this time.
func menu_open(id: String) -> Button:
	if menu_buttons.has(id) and is_instance_valid(menu_buttons[id]) and (menu_buttons[id] as Control).is_visible_in_tree():
		return menu_buttons[id]
	for g in MENU_GROUPS:
		if id in MENU_GROUPS[g]:
			menu_group = g
			show_menu()
			return menu_buttons.get(id)
	return null


## The playtest drivers find the menu's buttons by node name ("Menu_campaign") or label ("CAMPAIGN"): when the main
## menu is up and `what` names a button of another group, that group is opened (true). Labels in English or shown.
const MENU_LABELS := {"tutorial": "TUTORIAL", "campaign": "PLAY ALONE", "skirmish": "SKIRMISH", "worldwar": "ON THIS DEVICE",
	"online": "UNRANKED", "ranked": "RANKED", "tournament": "TOURNAMENTS", "replays": "REPLAYS", "editor": "EDITOR", "settings": "SETTINGS",
	"exit": "EXIT", "continue": "CONTINUE", "achievements": "ACHIEVEMENTS"}

func menu_reveal(what: String) -> bool:
	if not on_menu():
		return false
	var w := what.strip_edges().to_upper()
	for id in MENU_LABELS:
		var en: String = MENU_LABELS[id]
		if w == ("MENU_" + id).to_upper() or w == en or w == Loc.t(en).to_upper():
			if menu_buttons.has(id) and is_instance_valid(menu_buttons[id]) and (menu_buttons[id] as Control).is_visible_in_tree():
				return false
			return menu_open(id) != null
	return false


## Is the main menu on screen (any level)?
func on_menu() -> bool:
	return game == null and is_instance_valid(_menu_grid) and _menu_grid.is_visible_in_tree()


## A question over the page (player-comforts: EXIT asks first): the words, YES (its label) and NO. Esc or the phone's
## back says NO, Enter says YES.
var _ask: Control = null


func ask(question: String, yes_label: String, on_yes: Callable) -> void:
	if is_instance_valid(_ask):
		_ask.queue_free()
	var o := AskBox.new()
	o.name = "AskBox"
	o.theme = UiStyle.theme()
	o.process_mode = Node.PROCESS_MODE_ALWAYS
	o.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ask = o
	ui_layer.add_child(o)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	o.add_child(dim)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	o.add_child(cc)
	var p := PanelContainer.new()
	cc.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	p.add_child(v)
	var ph := not Settings.pc()
	var l := UiStyle.text(Loc.t(question), 30 if ph else 24, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER, true)
	l.custom_minimum_size = Vector2(520 if ph else 440, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	v.add_child(row)
	var yes := _button(yes_label, func() -> void:
		o.queue_free()
		on_yes.call())
	yes.name = "Confirm_Yes"
	UiStyle.primary(yes, UiStyle.BAD)
	var no := _button("NO", func() -> void: o.queue_free())
	no.name = "Confirm_No"
	for b in [yes, no]:
		b.custom_minimum_size = Vector2(200, 64 if ph else 56)
		row.add_child(b)
	o.yes = yes
	o.no = no


class AskBox extends Control:
	var yes: Button
	var no: Button

	func _input(e: InputEvent) -> void:
		if not (e is InputEventKey) or not (e as InputEventKey).pressed or (e as InputEventKey).echo:
			return
		var k := (e as InputEventKey).keycode
		if k == KEY_ESCAPE:
			no.pressed.emit()
			get_viewport().set_input_as_handled()
		elif k in [KEY_ENTER, KEY_KP_ENTER]:
			yes.pressed.emit()
			get_viewport().set_input_as_handled()


## Is a question open (AskBox)? The phone's back closes it (says NO).
func ask_open() -> bool:
	return is_instance_valid(_ask) and _ask.is_inside_tree() and not _ask.is_queued_for_deletion()


## EXIT: save first (as the phone's back does), then close the game.
func quit_game() -> void:
	_autosave()
	if not OS.has_feature("web"):
		DirAccess.remove_absolute(RUNNING)     # (closed on purpose: not a crash)
	release_cursor_art()
	get_tree().quit()


## The custom cursor's picture is let go before the program ends: Input held it past the renderer, and freeing it
## then gave "Texture with GL ID ... leaked" / "RenderingServer::get_singleton() is null" on every EXIT (playtest
## 2026-11-21; the test machine's exit still ended in a crash inside the engine afterwards, see the report).
static func release_cursor_art() -> void:
	Input.set_custom_mouse_cursor(null)


## Place the title and the grid by the screen's fractions; on a small screen the buttons keep their minimum size
## and the grid grows down and right from the same corner.
func _layout_menu() -> void:
	if not is_instance_valid(_menu_grid):
		return
	var pc := Settings.pc()
	var vs := _menu_grid.size
	if vs.x < 10.0:
		vs = get_viewport().get_visible_rect().size
	var head := menu_group != ""
	var geo := menu_geometry(vs, pc)
	var bs: Vector2 = geo[0]
	var gap: Vector2 = geo[1]
	var o: Vector2 = geo[2]
	# the title: one line filling its box's width (or its height, whichever is tighter); in a group it takes the top
	# 58% of the room above the grid and the group's name the rest, so the grid stays where it is (a heading pushing it
	# down sent the second row into the cross on 16:9 and BACK alone onto a third row)
	if is_instance_valid(_menu_title):
		var tr := Rect2(MENU_TITLE.position * vs, MENU_TITLE.size * vs)
		tr.size.y = maxf(tr.size.y, o.y - tr.position.y - 6.0)    # (down to the grid when the buttons grew)
		var hr := Rect2()
		if head and is_instance_valid(_menu_head):
			var room := o.y - tr.position.y - 4.0
			tr.size.y = floorf(room * MENU_HEAD_SPLIT)
			hr = Rect2(Vector2(tr.position.x + 2.0, tr.end.y), Vector2(MENU_COLS * bs.x + (MENU_COLS - 1) * gap.x, room - tr.size.y))
		var f: Font = _menu_title.get_theme_font("font")
		var w100 := f.get_string_size(_menu_title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x
		var sz := int(minf(100.0 * (tr.size.x - 12.0) / maxf(1.0, w100), 100.0 * tr.size.y / f.get_height(100)))
		_menu_title.add_theme_font_size_override("font_size", maxi(sz, 16))
		_menu_title.position = tr.position
		_menu_title.size = tr.size
		if hr.size.y > 0.0:
			# the group's name: one line as wide as the grid's four columns at most, its size fitting the room
			var hf: Font = _menu_head.get_theme_font("font")
			var hw := hf.get_string_size(_menu_head.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x
			var hs := int(minf(100.0 * (hr.size.x - 12.0) / maxf(1.0, hw), 100.0 * hr.size.y / hf.get_height(100)))
			_menu_head.add_theme_font_size_override("font_size", clampi(hs, 12, 44))
			_menu_head.position = hr.position
			_menu_head.size = hr.size
	var ids: Array = []
	for id in MENU_GROUPS.get(menu_group, []):
		if menu_buttons.has(id):
			ids.append(id)
	var cells := menu_cells(vs, pc, ids.size())
	var bottom := o.y
	for i in ids.size():
		var b: Button = menu_buttons[ids[i]]
		b.custom_minimum_size = Vector2.ZERO
		_fit_button_font(b, bs, pc)
		b.position = cells[i]
		b.size = bs
		bottom = maxf(bottom, cells[i].y + bs.y + gap.y)
	if is_instance_valid(_menu_note):
		# (under the grid; moved right of the cross when it would lie over it)
		var w := MENU_COLS * bs.x + (MENU_COLS - 1) * gap.x
		var nr := Rect2(Vector2(o.x, bottom), Vector2(w, 60))
		var ko := menu_keepout(vs)
		if nr.intersects(ko):
			nr.position.x = ko.end.x + gap.x
			nr.size.x = maxf(w - (nr.position.x - o.x), 240.0)
		_menu_note.position = nr.position
		_menu_note.size = Vector2(nr.size.x, 0)
		_menu_note.custom_minimum_size.x = nr.size.x


## Where the cross of the painting is on a screen of size `vs` (the backdrop covers the screen, centred: MenuBackdrop
## _draw), with a margin round it.
static func menu_keepout(vs: Vector2) -> Rect2:
	if not StillGallery.is_default():
		return Rect2(-9999, -9999, 0, 0)      # (a campaign still has no cross to keep clear of)
	var sc := maxf(vs.x / MENU_PAINT.x, vs.y / MENU_PAINT.y)
	var off := (vs - MENU_PAINT * sc) * 0.5
	return Rect2(off + MENU_CROSS.position * sc, MENU_CROSS.size * sc).grow(6.0)


## The corners of the first `n` grid cells in reading order (MENU_COLS a row) that don't touch the cross.
static func menu_cells(vs: Vector2, pc: bool, n: int) -> Array[Vector2]:
	var geo := menu_geometry(vs, pc)
	var bs: Vector2 = geo[0]
	var gap: Vector2 = geo[1]
	var o: Vector2 = geo[2]
	var ko := menu_keepout(vs)
	var out: Array[Vector2] = []
	var i := 0
	while out.size() < n and i < 64:
		var p := o + Vector2(i % MENU_COLS, i / MENU_COLS) * (bs + gap)
		if not Rect2(p, bs).intersects(ko):
			out.append(p)
		i += 1
	return out


## The grid on a screen of size `vs`: [button size, gap, first button's corner] (slot i at o + (i % MENU_COLS,
## i / MENU_COLS) * (bs + gap)).
static func menu_geometry(vs: Vector2, pc: bool) -> Array:
	var mn := MENU_MIN_PC if pc else MENU_MIN_MOBILE
	var bs := Vector2(maxf(MENU_BTN.x * vs.x, mn.x), maxf(MENU_BTN.y * vs.y, mn.y)).floor()
	var gap := Vector2(maxf(MENU_GAP.x * vs.x, 8.0), maxf(MENU_GAP.y * vs.y, 8.0)).floor()
	return [bs, gap, (MENU_ORIGIN * vs).floor()]


## The biggest font (up to the button's own) whose every line fits the button. A label of several words may go on two
## lines when that lets it stay bigger (QA 2026-11-08: HOW TO PLAY / COMO JOGAR shrank to half the size of the
## buttons beside it at 1280x720).
func _fit_button_font(b: Button, bs: Vector2, pc: bool) -> void:
	var fs0: int = b.get_meta("fs", 20 if pc else 22)
	var f: Font = b.get_theme_font("font")
	if not b.has_meta("shown"):
		b.set_meta("shown", b.atr(b.text))      # (as shown: the button's text is translated when drawn)
	var shown := String(b.get_meta("shown"))
	# the room inside the button's frame (its style's margins: a longer word in another language must shrink, never
	# widen the button over its neighbour; the owner, 2026-10-31: ESCARAMUÇA ran under ONLINE)
	var st: StyleBox = b.get_theme_stylebox("normal")
	var mx := 14.0
	var my := 6.0
	if st:
		mx = maxf(mx, st.get_margin(SIDE_LEFT) + st.get_margin(SIDE_RIGHT) + 6.0)
		my = maxf(my, st.get_margin(SIDE_TOP) + st.get_margin(SIDE_BOTTOM) + 2.0)
	var oc: int = b.get_theme_constant("outline_size")
	# the biggest size at which the text fits, its lines broken at spaces where they are too wide (HOW TO / PLAY;
	# CONTINUE's second line, the factions and the clock, was cut off at the floor size: "(Clockwork vs Brood,")
	var room_w := bs.x - mx - oc
	var room_h := bs.y - my
	var best_fs := 9
	var best := shown
	var fs := fs0
	while fs >= 9:
		var out: PackedStringArray = []
		var fits := true
		for ln in shown.split("\n"):
			var cur := ""
			for w in ln.strip_edges().split(" ", false):
				var tryl := w if cur == "" else cur + " " + w
				if cur != "" and f.get_string_size(tryl, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room_w:
					out.append(cur)
					cur = w
				else:
					cur = tryl
			out.append(cur)
		for ln in out:
			if f.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room_w:
				fits = false
		if fits and out.size() * f.get_height(fs) <= room_h:
			best_fs = fs
			best = "\n".join(out)
			break
		fs -= 1
	if best != b.text:
		b.text = best           # (translated already: the menu is built again when the language changes)
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	b.add_theme_font_size_override("font_size", best_fs)
	b.clip_text = true          # (whatever happens, the text never makes the button bigger than its slot)


## The button Esc, the phone's back and the browser's back press on this page (null: none).
func _set_back(b: Button) -> void:
	_esc_button = b
	if b != null and not b.has_theme_stylebox_override("normal"):
		UiStyle.back(b)      # (a page's way back, whatever its words: red, the owner 2026-11-28)
	if b != null and OS.has_feature("web"):
		_web_back_guard()


## Esc / back: press this page's BACK (menus only, never in a match). True when there was one.
## An open dropdown list is closed first (playtest 2026-11-21: Esc on an open list left the whole setup page).
func menu_back() -> bool:
	if is_instance_valid(_list_shade) and _list_shade.is_inside_tree() and not _list_shade.is_queued_for_deletion():
		_list_shade.queue_free()
		_list_shade = null
		return true
	var eb: Button = _esc_button
	if game != null and game.edit_mode and is_instance_valid(_editor) and is_instance_valid(_editor.back_button):
		eb = _editor.back_button      # (the map editor runs a Game, but it is a page: its BACK answers Esc and the phone's back; qa-click-sweep)
	elif game != null:
		return false
	if not is_instance_valid(eb) or not eb.is_visible_in_tree():
		eb = _page_back(ui_layer)      # (a page that builds itself again marks its BACK: meta "page_back")
	if not is_instance_valid(eb) or not eb.is_visible_in_tree() or eb.disabled:
		return false
	eb.pressed.emit()
	return true


## The BACK a page marked with the meta "page_back" (pages that rebuild their buttons: the layout editor).
func _page_back(n: Node) -> Button:
	for c in n.get_children():
		if c is Button and c.has_meta("page_back") and (c as Button).is_visible_in_tree() and not c.is_queued_for_deletion():
			return c
		var r := _page_back(c)
		if r != null:
			return r
	return null


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE:
		if menu_back():
			get_viewport().set_input_as_handled()


## The browser's back button: while a menu page has a BACK, one history entry of ours sits on top (pushed once);
## the browser's back takes it off (popstate) and the game goes back a level instead of leaving the page.
var _web_back_cb: JavaScriptObject

func _web_back_guard() -> void:
	if _web_back_cb == null:
		_web_back_cb = JavaScriptBridge.create_callback(_on_web_back)
		var w := JavaScriptBridge.get_interface("window")
		w.hfBackCb = _web_back_cb
		JavaScriptBridge.eval("window.addEventListener('popstate', function () { window.hfGuard = false; if (window.hfBackCb) window.hfBackCb(); });", true)
	JavaScriptBridge.eval("if (!window.hfGuard) { try { history.pushState({hf: 1}, ''); window.hfGuard = true; } catch (x) {} }", true)


func _on_web_back(_args: Array) -> void:
	menu_back.call_deferred()


## ONLINE: host a game or join one by room code (ui/multiplayer_menu.gd).
## CAMPAIGN: the storyline's hub, its war table, briefings (scripts/campaign/campaign_menu.gd).
func show_campaign() -> void:
	CampaignMenu.show(self)


## PLAY > CAMPAIGN (alone or with a friend) opens on the CAMPAIGNS page: the campaign slots (campaign-slots,
## docs/campaign_slots.md); CONTINUE on a slot goes to its hub (show_campaign).
func show_campaign_slots() -> void:
	CampaignMenu.slots(self)


## TUTORIAL: the lessons (scripts/campaign/tutorial_menu.gd; docs/tutorial.md).
func show_tutorial() -> void:
	TutorialMenu.show(self)


## RANKED: sign in, the queue, the leaderboard (ui/ranked_menu.gd; docs/online_ranked.md).
func show_ranked(start_state := "") -> void:
	var root := _page()
	var rm := RankedMenu.new()
	rm.main = self
	root.add_child(rm)
	rm.build(start_state)


func show_online() -> void:
	var root := _page()
	var mm := MultiplayerMenu.new()
	mm.main = self
	root.add_child(mm)
	mm.build()


## Match logs: every finished match (and the one still going) with a COPY button, to
## paste into a playtest report.
func show_logs() -> void:
	var root := _page()
	# on a panel like the other pages (the text sat straight on the busy backdrop, hard to read)
	var pan := PanelContainer.new()
	pan.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pan.offset_left = 24
	pan.offset_right = -24
	pan.offset_top = 12
	pan.offset_bottom = -12
	root.add_child(pan)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pan.add_child(v)
	v.add_child(UiStyle.heading("MATCH LOGS", 40, UiStyle.TRIM))
	v.add_child(UiStyle.text("COPY puts a match's log on the clipboard, ready to paste.", 17, UiStyle.MUTED))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	var files := Array(DirAccess.get_files_at("user://logs")) if DirAccess.dir_exists_absolute("user://logs") else []
	files = files.filter(func(f: String) -> bool: return f.begins_with("match_") or f == "unfinished.txt")   # (Godot keeps its own logs there too)
	files.sort()
	files.reverse()
	if files.has("unfinished.txt"):
		files.erase("unfinished.txt")
		files.push_front("unfinished.txt")
	if files.is_empty():
		list.add_child(UiStyle.text("No logs yet: play a match.", 20, UiStyle.MUTED))
	for fn in files:
		var path: String = "user://logs/" + fn
		var txt := FileAccess.get_file_as_string(path)
		var lines := txt.split("\n")
		var what: String = lines[1] if lines.size() > 1 else ""
		var result := ""
		for ln in lines:
			if ln.begins_with("RESULT"):
				result = ln
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		list.add_child(row)
		var name: String = Loc.t("Unfinished or closed match") if fn == "unfinished.txt" else fn.trim_prefix("match_").trim_suffix(".txt").replace("_", "  ").replace("T", " ")
		var l := UiStyle.text("%s   ·   %s%s" % [name, what, ("   ·   " + result) if result != "" else ""], 17, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # (was cut off on a phone)
		row.add_child(l)
		var b := _button("COPY", func() -> void: pass)
		b.custom_minimum_size = Vector2(130, 46)
		b.pressed.connect(func() -> void:
			DisplayServer.clipboard_set(txt)
			b.text = "COPIED!")
		row.add_child(b)
	var back := _button("BACK", func() -> void: show_menu())
	_set_back(back)
	back.custom_minimum_size = Vector2(200, 54)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(back)


func _faction_card(f: String) -> Control:
	var p := PanelContainer.new()
	var sb := UiStyle.box(Color(0.08, 0.07, 0.055, 0.78), UiStyle.accent(f).darkened(0.1), 2, 12, 12.0)
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size = Vector2(170, 0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var img := TextureRect.new()
	img.texture = _faction_icon(f)       # (the faction's emblem, owner 2026-11-13; it was its hall's picture)
	img.custom_minimum_size = Vector2(140, 130)
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	v.add_child(img)
	v.add_child(UiStyle.heading(Defs.FACTIONS[f]["name"].to_upper(), 19, UiStyle.accent(f).lightened(0.35)))
	var tag := UiStyle.text(UiStyle.FACTION_TAG[f], 14, UiStyle.MUTED)
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tag.custom_minimum_size.x = 140
	v.add_child(tag)
	return p


## REPLAYS: every recorded match (ui/replays_menu.gd, docs/replays.md).
func show_replays(note := "", good := true) -> ReplaysMenu:
	var root := _page()
	var rm := ReplaysMenu.new()
	rm.main = self
	root.add_child(rm)
	rm.build()
	if note != "":
		rm.say(note, good)
	return rm


var _replay_data := {}         # the replay start_replay hands to start()


## Watch a replay: the match's setup builds the map, then a puppet game plays the recorded pictures (ReplayPlayer).
func start_replay(path: String) -> void:
	var d := ReplayPlayer.load_file(path)
	if d.has("error"):
		show_replays(Loc.t("Can't play it: %s") % Loc.t(String(d["error"])), false)
		return
	var cfg: Dictionary = (d["header"]["cfg"] as Dictionary).duplicate(true)
	cfg["replay"] = true
	cfg.erase("lab")
	Defs.cw_roster = bool(d["header"].get("cw_roster", false))
	_replay_data = d
	_mark_running("watching a replay: %s" % path.get_file())
	start(cfg)
	if game:
		game.process_mode = Node.PROCESS_MODE_PAUSABLE


## Leave a replay for the REPLAYS page.
func _to_replays() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Sfx.hush = false
	if game:
		game.queue_free()
		game = null
	if Music.me:
		Music.me.menu()
	show_replays()


## Sandbox (a match where you can spawn anything) or the map editor.
func show_editor_menu() -> void:
	var root := _page()
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(c)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = 620
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	v.add_child(UiStyle.heading("EDITOR", 40, UiStyle.TRIM))
	for it in [["SANDBOX", "Set up any match, then spawn any unit or building for any player, hand out resources, lift the fog, take control of any side, switch AIs off and speed up time.", func() -> void:
				sandbox_lobby = true
				show_skirmish()],
			["MAP EDITOR", "Maps of any size, 1v1 to 4v4: paint high ground, ramps, water or lava, fords, trees and rocks in any biome, place decorations and start and hall spots with their teams, mirror it all for fairness, CHECK it, then save and play it in Skirmish.", func() -> void: show_map_editor()]]:
		var b := _button(it[0], it[2])
		b.custom_minimum_size.y = 64
		b.add_theme_font_override("font", UiStyle.title_font())
		b.add_theme_font_size_override("font_size", 26)
		v.add_child(b)
		var l := UiStyle.text(it[1], 16, UiStyle.MUTED)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var back := _button("BACK", func() -> void: show_menu())
	_set_back(back)
	v.add_child(back)


var sandbox_lobby := false
var last_replay := ""                 # the last finished match's replay file ("" none)
var ladder: LadderClient              # RANKED: the ladder service's client (kept while the game runs: its sign-in)
var ranked_match := ""                # RANKED: the match being played (its result is asked for at the end)
var _editor: MapEditor


## CLOCKWORK LAB (taken off the EDITOR menu and Settings by the owner, 2026-11-15; kept for the test and picture tools): a match at once, you as the Clockwork against a computer that never attacks, on an open map,
## with the whole experimental roster unlocked and plenty of ore (scripts/cw_lab.gd).
func start_lab() -> void:
	start({"map": "greenhold", "lab": true, "sandbox": true, "slots": [
		{"who": "you", "faction": "clockwork", "colour": 0, "side": 0},
		{"who": "easy", "faction": "crown", "colour": 1, "side": 1, "strategy": "balanced"}]})


## The map editor on one of your maps (by name), on a map's data (a new map of a chosen
## size, or one picked in the editor's LOAD), or on a blank classic-size map. The world is
## built at the map's size (Game.W x Game.H follow it).
func show_map_editor(name := "", data := {}) -> void:
	_clear_ui()
	if game:
		game.queue_free()
	if name != "":
		data = MapGen.load_custom(name)
	var sz := MapGen.custom_size(data)
	game = Game.new()
	game.edit_mode = true
	game.map_id = "blank:%dx%d" % [sz.x, sz.y]
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(game)
	_editor = MapEditor.new()
	_editor.game = game
	ui_layer.add_child(_editor)
	_editor.load_from(data)
	_editor.reopen_requested.connect(func(d: Dictionary) -> void: show_map_editor.call_deferred("", d))
	_editor.back_requested.connect(func() -> void:
		game.queue_free()
		game = null
		show_editor_menu())
	_editor.play_requested.connect(func(id: String, _n: int) -> void:
		game.queue_free()
		game = null
		_pick_map(id)          # (as the lobby's own pick: a 2v2 map gets four players two a side; only trimmed before,
		show_skirmish())       # so a 4-start 2v2 map from PLAY started as a 1v1; playtest 2026-11-21)


## The Settings tabs, one shown at a time (the last one picked is kept for the session).
const SETTINGS_TABS := ["GAMEPLAY", "DISPLAY", "SOUND", "EXPERIMENTAL", "OTHER"]
var settings_tab := "GAMEPLAY"
var _settings_root: Control           # the open Settings page (F11 rebuilds it so FULL SCREEN shows the change)
var _reset_armed := false             # RESET SETTINGS pressed once: the next press resets


func show_settings(tab := "") -> void:
	_match_music = false
	if tab != "":
		settings_tab = tab
	if not SETTINGS_TABS.has(settings_tab):
		settings_tab = "GAMEPLAY"
	var root := _settings_page()
	_settings_root = root
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(c)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = 640
	c.add_child(p)
	# the tab's list scrolls when it's taller than the screen (a phone in a browser: FULL SCREEN too);
	# the heading, the tabs and BACK stay pinned above it so BACK is always on screen
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 7)
	p.add_child(outer)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	outer.add_child(top)
	var head := UiStyle.heading("SETTINGS", 36, UiStyle.TRIM)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(head)
	var top_back := _button("BACK", func() -> void:
		if _match_settings:
			close_match_settings()        # (in a match: back to the match's MENU)
		else:
			show_menu())
	top_back.custom_minimum_size = Vector2(150, 46)
	_set_back(top_back)
	top.add_child(top_back)
	var tabs := HBoxContainer.new()
	tabs.name = "Tabs"
	tabs.add_theme_constant_override("separation", 4)
	outer.add_child(tabs)
	for t in SETTINGS_TABS:
		var tb := Button.new()
		tb.name = "Tab_" + t
		tb.text = t
		tb.custom_minimum_size = Vector2(0, 44)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.add_theme_font_size_override("font_size", 15)
		if t == settings_tab:
			UiStyle.chosen(tb)
		var tt: String = t
		tb.pressed.connect(func() -> void:
			_web_fullscreen()
			Sfx.play_any(["ui/click", "click"])
			_reset_armed = false
			show_settings(tt))
		tabs.add_child(tb)
	var scr := ScrollContainer.new()
	scr.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scr)
	var v := VBoxContainer.new()
	v.name = "Rows"
	v.add_theme_constant_override("separation", 6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scr.add_child(v)
	for row in settings_rows(settings_tab):
		v.add_child(row)
	(func() -> void:
		if is_instance_valid(scr):
			scr.custom_minimum_size.y = minf(v.get_combined_minimum_size().y, get_viewport().get_visible_rect().size.y - 170.0)).call_deferred()


## SETTINGS IN A MATCH (the owner, 2026-10-31: "when we press MENU, we should get access to the settings button so we
## can change hotkeys and things during a match"): the match MENU's SETTINGS opens this same tabbed page as an overlay
## over the match (scripts/ui/hud.gd settings_requested). Single player the match is paused meanwhile (and goes on as it
## was when it closes); online it keeps running. BACK or Esc closes it, back to the match's MENU. The rows are the same
## (settings_rows); what only a new match picks up is dimmed with "(next match)", and what makes no sense mid-match
## (RESET SETTINGS, the animation viewer, the patch notes) is left out. SOUND's MUSIC PLAYER opens the in-match player
## (show_music) on the same overlay; the MENU's MUSIC PLAYER opens it straight away (open_match_music).
var _match_settings := false          # the Settings page is open over a match
var _match_overlay: Control           # its page (over the HUD, under nothing)
var _match_paused_by_us := false      # opening it paused the match (single player): closing it resumes
var _match_smoke := -1                # the powder smoke level when it opened (changed: the match's smoke is rebuilt)
var _match_music := false             # the overlay shows the music player (open_match_music / show_music)
var _match_music_from := ""           # where its BACK goes: "menu" (the match MENU) or "settings" (Settings > SOUND)


func open_match_settings(tab := "") -> void:
	if not _enter_match_overlay():
		return
	show_settings(tab)


## The MUSIC PLAYER over a match (the match MENU's MUSIC PLAYER, or Settings > SOUND > MUSIC PLAYER in a match): the
## same overlay as Settings, so the same rule for pausing (single player paused; online, spectating, a replay or a
## finished match go on). Local only: online each player hears their own music.
func open_match_music() -> void:
	if not _enter_match_overlay():
		return
	_match_music_from = "menu"
	show_music()


## Open the overlay over the match (Settings or the music player): the HUD takes no input meanwhile, single player paused.
func _enter_match_overlay() -> bool:
	if game == null or game.hud == null:
		return false
	var hud = game.hud
	if _match_settings:
		return true                     # (already open: Settings -> MUSIC PLAYER)
	_match_settings = true
	hud.settings_open = true
	_match_smoke = Settings.powder_smoke_level()
	_match_paused_by_us = false
	if not hud.paused and game.net == null and game.replay == null and not game.over:
		hud.set_paused(true)
		_match_paused_by_us = true
	return true


func close_match_settings() -> void:
	if is_instance_valid(_match_overlay):
		_match_overlay.queue_free()
	_match_overlay = null
	_settings_root = null
	_match_settings = false
	_match_music = false
	_match_music_from = ""
	_esc_button = null
	if game == null or game.hud == null:
		return
	var hud = game.hud
	hud.settings_open = false
	_apply_match_settings()
	if _match_paused_by_us and hud.paused:
		hud.set_paused(false)
	_match_paused_by_us = false
	hud._sig.clear()
	hud._redraw_t = 0.0


## What a changed setting needs to show in the running match (the rest is read as it is drawn: the hotkeys, grid keys,
## interface size, health and charge bars, tooltips, minimap, area marks, volumes, full screen).
func _apply_match_settings() -> void:
	if game == null:
		return
	var lv := Settings.powder_smoke_level()
	if lv != _match_smoke and game.powder_smoke != null and PowderSmoke.force < 0:
		var old: PowderSmoke = game.powder_smoke
		var ps := PowderSmoke.new()
		ps.setup(game, lv)
		old.add_sibling(ps)
		old.queue_free()
		game.powder_smoke = ps
		_match_smoke = lv
	if game.exp_spots != null and is_instance_valid(game.exp_spots):
		game.exp_spots.refresh()
		game.exp_spots.queue_redraw()
	for e in game.units + game.buildings:      # (the health and charge bars: drawn again now, paused too)
		if is_instance_valid(e):
			(e as CanvasItem).queue_redraw()


## The Settings page's root: a fresh menu page, or in a match a dimmed overlay over the match.
func _settings_page() -> Control:
	if not _match_settings or game == null:
		return _page()
	if is_instance_valid(_match_overlay):
		_match_overlay.queue_free()
	_esc_button = null
	var o := Control.new()
	o.name = "MatchSettings"
	o.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	o.theme = UiStyle.theme()
	o.mouse_filter = Control.MOUSE_FILTER_STOP           # (nothing reaches the map under it)
	o.process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.04, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	o.add_child(dim)
	ui_layer.add_child(o)
	_match_overlay = o
	return o


## In a match: a row only a new match picks up, dimmed with "(next match)" in its title; `lock` also disables its
## buttons (a choice that opens a page of its own).
func _next_match(row: Control, lock := false) -> Control:
	if not _match_settings:
		return row
	row.modulate.a = 0.5
	var done := false
	for c in row.get_children():
		if c is Label and not done:
			(c as Label).text = Loc.t(String((c as Label).text)) + " " + Loc.t("(next match)")
			done = true
		if lock and c is BaseButton:
			(c as BaseButton).disabled = true
	return row


## The rows of one Settings tab. Every row that holds a setting is tagged with its id
## (meta "setting"): tools/test_settings_tabs.gd checks each one shows in exactly one tab.
func settings_rows(tab: String) -> Array:
	var rows: Array = []
	var redo := func() -> void: show_settings()
	match tab:
		"GAMEPLAY":
			var lh := _row("LANGUAGE")
			lh.add_child(LangPicker.make(redo, Vector2(42, 28)))
			rows.append(_tag(lh, "language"))
			rows.append(_tag(_next_match(_choice_row("PLAYING ON", Loc.t("COMPUTER") if Settings.pc() else Loc.t("MOBILE"), func() -> void: show_device()), true), "device"))
			if Settings.pc():
				rows.append(_tag(_toggle_row("COMMAND KEYS", func() -> bool: return Settings.grid_keys, func() -> void:
					Settings.grid_keys = not Settings.grid_keys
					Settings.save_all(), "GRID (QWER/ASDF/ZXCV)", "BY NAME"), "grid_keys"))
			else:
				rows.append(_tag(_toggle_row("ONE-FINGER DRAG", func() -> bool: return Settings.drag_mode == "box", func() -> void:
					Settings.drag_mode = "pan" if Settings.drag_mode == "box" else "box"
					Settings.save_all(), "BOX-SELECTS", "MOVES THE VIEW"), "drag_mode"))
			rows.append(_tag(_choice_row("INTERFACE LAYOUT & HOTKEYS", "OPEN", func() -> void: show_layout()), "layout"))
			rows.append(_tag(_toggle_row("TOOLTIPS", func() -> bool: return Settings.tooltips, func() -> void:
				Settings.tooltips = not Settings.tooltips
				Settings.save_all()), "tooltips"))
			rows.append(_tag(_toggle_row("BUILD GRID", func() -> bool: return Settings.build_grid, func() -> void:
				Settings.build_grid = not Settings.build_grid
				Settings.save_all()), "build_grid"))
			rows.append(_tag(_toggle_row("SHOW APM", func() -> bool: return Settings.show_apm, func() -> void:
				Settings.show_apm = not Settings.show_apm
				Settings.save_all()), "show_apm"))      # (the APM counter beside the match clock: ui-hud-pass)
			rows.append(_tag(_toggle_row("WHEN THE GAME IS BUSY", func() -> bool: return Settings.busy_slow, func() -> void:
				Settings.busy_slow = not Settings.busy_slow
				Settings.save_all(), "SLOW DOWN", "KEEP UP"), "busy_slow"))      # (perf-late-game: Settings.steps_cap)
			rows.append(_hint("SLOW DOWN: when a huge battle is more than your computer can work out in real time, the game runs a little slower and the picture stays smooth. KEEP UP: the clock keeps pace, but the picture comes in jerks."))
			var keeps := [10, 20, 30, 50, 100]
			rows.append(_tag(_choice_row("REPLAYS KEPT", Loc.t("NEWEST %d") % Settings.replays_keep, func() -> void:
				var i := keeps.find(Settings.replays_keep)
				Settings.replays_keep = keeps[(i + 1) % keeps.size()]
				Settings.save_all()
				show_settings()), "replays_keep"))
			var rec_names := {"mixed": "MIXED", "full": "FULL", "light": "LIGHT", "off": "OFF"}
			var rec_rows: Array = [_tag(_choice_row("REPLAY RECORDING", Loc.t(rec_names[Settings.replay_mode()]), func() -> void:
				var modes: Array = Settings.REPLAY_MODES
				Settings.replay_rec = modes[(modes.find(Settings.replay_mode()) + 1) % modes.size()]
				Settings.save_all()
				show_settings()), "replay_rec"),
				_hint({"mixed": "The orders and a whole picture every 10 seconds: almost free while you play; the replay plays the match again from them, close but not exact.",
					"full": "5 pictures a second: the smoothest replays.", "light": "2 pictures a second: lighter for a phone late in a match; replays still glide.",
					"off": "No replays of your own matches (online games still record)."}[Settings.replay_mode()])]
			rows.append_array(rec_rows)
			var rh := _row("ONLINE RELAY ADDRESS")
			var rhe := LineEdit.new()
			rhe.text = Settings.relay_url
			rhe.placeholder_text = "wss://pocketrts-relay.salgarellius-rts.workers.dev"
			rhe.custom_minimum_size = Vector2(260, 44)
			rhe.text_changed.connect(func(x: String) -> void:
				Settings.relay_url = x.strip_edges()
				Settings.save_all())
			UiStyle.touch_text(rhe, "ONLINE RELAY ADDRESS")
			rh.add_child(rhe)
			rows.append(_tag(rh, "relay_url"))
		"DISPLAY":
			if Settings.can_window_full():
				rows.append(_tag(_toggle_row("FULL SCREEN", func() -> bool: return Settings.window_is_full(), func() -> void: toggle_window_full()), "window_full"))
				rows.append(_hint("F11 or Alt+Enter also switches it." if not OS.has_feature("web") else "F11 also works (the browser's own full screen)."))
			elif OS.has_feature("web"):
				rows.append(_tag(_toggle_row("FULL SCREEN", func() -> bool: return Settings.fullscreen, func() -> void:
					Settings.fullscreen = not Settings.fullscreen
					Settings.save_all()
					if Settings.fullscreen:
						_went_fullscreen = false
						_web_fullscreen()
					else:
						_web_leave_fullscreen()), "fullscreen"))
			var sizes := [0, 100, 125, 150, 175, 200]
			var sz_text := Loc.t("AUTO (%d%%)") % int(Settings.ui_scale_now() * 100) if Settings.ui_size == 0 else "%d%%" % Settings.ui_size
			rows.append(_tag(_choice_row("IN-GAME INTERFACE SIZE", sz_text, func() -> void:
				Settings.ui_size = sizes[(sizes.find(Settings.ui_size) + 1) % sizes.size()]
				Settings.save_all()
				show_settings()), "ui_size"))
			_access_rows(rows)           # (ACCESSIBILITY: colour-blind help, text size; ui-access-phone)
			# MAIN MENU PICTURE (owner 2026-11-29): the battle painting, a still seen in the campaign, or random
			rows.append(_tag(_choice_row("MAIN MENU PICTURE", StillGallery.label(), func() -> void:
				show_menu_pictures()), "menu_picture"))
			rows.append(_tag(_toggle_row("SHOW PICTURE REPORT BUTTON", func() -> bool: return Settings.still_report_btn, func() -> void:
				Settings.still_report_btn = not Settings.still_report_btn
				Settings.save_all()), "still_report_btn"))
			rows.append(_hint("A small flag on the campaign's paintings: report something that looks wrong in the picture in front of you. Your report stays on this device; nothing is sent by itself."))
			var mm := _row("MINIMAP SOLIDITY")
			var mms := HSlider.new()
			UiStyle.touch_slider(mms)
			mms.min_value = 0.2
			mms.max_value = 1.0
			mms.step = 0.05
			mms.value = Settings.mini_alpha
			mms.custom_minimum_size = Vector2(220, 44)
			mms.value_changed.connect(func(x: float) -> void:
				Settings.mini_alpha = x
				Settings.save_all())
			mm.add_child(mms)
			rows.append(_tag(mm, "mini_alpha"))
			var smoke_names := ["OFF", "LIGHT", "FULL", "THICK (experiment)"]
			rows.append(_tag(_choice_row("POWDER SMOKE", smoke_names[Settings.powder_smoke_level()], func() -> void:
				Settings.powder_smoke = (Settings.powder_smoke_level() + 1) % 4     # (off, light, full, thick; in a match: when Settings closes)
				Settings.save_all()
				show_settings()), "powder_smoke"))
			# SPEED OR LOOKS (perf-phone, docs/perf_phone.md): the HUD, the panels and the gear rings drawn less often on a
			# phone; the game plays out the same. AUTO = SPEED on a phone or tablet, LOOKS on a computer.
			var pm_names := {"": "AUTO: SPEED" if Settings.phone_hw() else "AUTO: LOOKS", "speed": "SPEED", "looks": "LOOKS"}
			rows.append(_tag(_choice_row("SPEED OR LOOKS", String(pm_names[Settings.perf_mode]), func() -> void:
				var order := ["", "speed", "looks"]
				Settings.perf_mode = order[(order.find(Settings.perf_mode) + 1) % order.size()]
				Settings.save_all()
				show_settings()), "perf_mode"))
			rows.append(_hint("SPEED (a phone's own choice): the top bar, the panels and the gear rings are drawn again less often, and the powder smoke is LIGHT unless you chose it. The game plays out the same."))
			rows.append(_tag(_choice_row("RENDER RESOLUTION", "REDUCED" if PerfMode.reduced_render() else "FULL", func() -> void:
				Settings.render_scale = 100 if PerfMode.reduced_render() else 60
				Settings.save_all()
				PerfMode.apply_render(get_tree())
				show_settings()), "render_scale"))
			rows.append(_hint("REDUCED: the picture is drawn at the game's own size and stretched to the screen: less work for a weak graphics chip, a little softer."))
			rows.append(_tag(_toggle_row("AREA MARKS", func() -> bool: return Settings.area_marks, func() -> void:
				Settings.area_marks = not Settings.area_marks
				Settings.save_all()), "area_marks"))
			rows.append(_tag(_toggle_row("SHOW EXPANSION SPOTS", func() -> bool: return Settings.expansion_spots, func() -> void:
				Settings.expansion_spots = not Settings.expansion_spots
				Settings.save_all()), "expansion_spots"))
			rows.append(_tag(_toggle_row("SHOW ROOTMAW SPOTS", func() -> bool: return Settings.rootmaw_spots, func() -> void:
				Settings.rootmaw_spots = not Settings.rootmaw_spots      # (a Brood player's best Rootmaw spots: RootmawSpots)
				Settings.save_all()), "rootmaw_spots"))
			rows.append(_tag(_choice_row("HEALTH BARS", ["ONLY WHEN NOT FULL", "ALWAYS"][Settings.health_bars], func() -> void:
				Settings.health_bars = 1 - Settings.health_bars       # (over units and buildings: Entity.health_bar_shown)
				Settings.save_all()
				show_settings()), "health_bars"))
			rows.append(_tag(_choice_row("BAND BUFF MARKS", ["ALWAYS", "SELECTED", "OFF"][Settings.band_marks], func() -> void:
				Settings.band_marks = (Settings.band_marks + 1) % 3      # (the Marching Band's buffs over soldiers' heads: MarchingBand.draw_marks)
				Settings.save_all()
				show_settings()), "band_marks"))
			# OVERLAY OPACITY (docs/overlay_alpha.md): how solid the bars, chevrons and marks over the units are
			var oo := _row("OVERLAY OPACITY")
			var oos := HSlider.new()
			UiStyle.touch_slider(oos)
			oos.min_value = 0.3
			oos.max_value = 1.0
			oos.step = 0.05
			oos.value = Settings.overlay_alpha
			oos.custom_minimum_size = Vector2(220, 44)
			oos.value_changed.connect(func(x: float) -> void:
				Settings.overlay_alpha = x          # (Entity.ov_a: units redraw when it changes, the chevrons too)
				Settings.save_all())
			oo.add_child(oos)
			rows.append(_tag(oo, "overlay_alpha"))
			rows.append(_hint("Bars, chevrons and marks over the units are see-through so they don't hide the men; the selected units and the one under the mouse show them at full strength."))
			rows.append(_tag(_toggle_row("SHOW CHARGE BARS", func() -> bool: return Settings.charge_bars, func() -> void:
				Settings.charge_bars = not Settings.charge_bars       # (the thin charge bar over own Clockwork units)
				Settings.save_all()), "charge_bars"))
		"SOUND":
			rows.append(_tag(_volume_row("MUSIC", "music"), "music"))
			rows.append(_tag(_volume_row("SOUND", "sound"), "sound"))
			rows.append(_tag(_volume_row("AMBIENCE", "ambience"), "ambience"))
			rows.append(_hint("The speaker beside a bar mutes it."))
			# AUDIO MIX (job audio-study, docs/audio_study.md): the study's clearer mix, or the game as it sounded before
			rows.append(_tag(_choice_row("AUDIO MIX", ["AS BEFORE", "CLEARER"][Settings.audio_mix], func() -> void:
				Settings.audio_mix = 1 - Settings.audio_mix
				Settings.save_all()
				Sfx.apply_mix()
				show_settings()), "audio_mix"))
			rows.append(_hint("CLEARER: the harshest sounds softened, every voice at the same level, the fight a little quieter while a voice, the announcer or a story line speaks, nearby fighting heard before fighting off to the side, and a guard against crackle when many sounds play at once. AS BEFORE: the game as it sounded until now, to compare."))
			# the spectator's narrator (0.27.0): the AI STORY read out loud while watching computers or a replay
			rows.append(_tag(_toggle_row("SPECTATOR NARRATOR", func() -> bool: return Settings.narrator, func() -> void:
				Settings.narrator = not Settings.narrator
				Settings.save_all()
				if game and game.ai_story and not Settings.narrator:
					game.ai_story.narrator.stop()), "narrator"))
			var nv := _row("NARRATOR VOLUME")
			var nvs := HSlider.new()
			UiStyle.touch_slider(nvs)
			nvs.min_value = 0
			nvs.max_value = 100
			nvs.step = 5
			nvs.value = Settings.narrator_volume
			nvs.custom_minimum_size = Vector2(220, 44)
			nvs.value_changed.connect(func(x: float) -> void:
				Settings.narrator_volume = int(x)
				Settings.save_all())
			nv.add_child(nvs)
			rows.append(_tag(nv, "narrator_volume"))
			var rates := [0.8, 1.0, 1.1, 1.3, 1.6]
			rows.append(_tag(_choice_row("NARRATOR SPEED", "%.1fx" % Settings.narrator_rate, func() -> void:
				var i := rates.find(Settings.narrator_rate)
				Settings.narrator_rate = rates[(i + 1) % rates.size()]
				Settings.save_all()
				show_settings()), "narrator_rate"))
			rows.append(_hint("The narrator reads the computers' big decisions out loud while you watch them play (the AI STORY panel; N or its speaker mutes it). It uses your system's voices: without one for your language the story is text only."))
			# the music player (in a match too, over the match: playing, spectating, replays; owner 2026-12-06)
			rows.append(_tag(_choice_row("MUSIC PLAYER", "OPEN", func() -> void:
				if _match_settings:
					_match_music_from = "settings"
				show_music()), "music_player"))
		"EXPERIMENTAL":
			rows.append(_hint("Experiments being tried out. They apply from the next match."))
			rows.append(_tag(_next_match(_toggle_row("TURNING GEARS (experiment)", func() -> bool: return Settings.gear_turn, func() -> void:
				Settings.gear_turn = not Settings.gear_turn       # (from the next match: a match keeps the rule it started with)
				Settings.save_all())), "gear_turn"))
		"OTHER":
			if _match_settings:        # (a match: no pages of their own, no reset; the version only)
				rows.append(_hint("Patch notes, the animation viewer and RESET SETTINGS are in the main menu's Settings."))
				rows.append(_hint(Loc.t("Version %s") % version))
				return rows
			rows.append(_tag(_choice_row("PATCH NOTES", "OPEN", func() -> void: show_patch_notes()), "patch_notes"))
			rows.append(_tag(_choice_row("ACHIEVEMENTS", Loc.t("%d OF %d") % [Achievements.earned_count(), Achievements.LIST.size()], func() -> void: show_achievements(true)), "achievements"))
			rows.append(_tag(_choice_row("ANIMATION VIEWER", "OPEN", func() -> void: show_anim_viewer()), "anim_viewer"))
			if DevTools.still_viewer():        # (still-review: the designer's tool; off at release, DevTools)
				rows.append(_tag(_choice_row("STILLS VIEWER", "OPEN", func() -> void: show_still_viewer()), "still_viewer"))
			rows.append(_tag(_choice_row("RESET SETTINGS", "PRESS AGAIN TO RESET" if _reset_armed else "RESET", func() -> void:
				if _reset_armed:
					_reset_armed = false
					Settings.reset()
					TextScale.apply_all()
					_access_recolour()
				else:
					_reset_armed = true
				show_settings()), "reset"))
			rows.append(_hint("Back to the starting choices; the language, device, sound and relay stay."))
			rows.append(_hint(Loc.t("Version %s") % version))
	return rows


## Settings > DISPLAY, ACCESSIBILITY (job ui-access-phone, docs/ui_access_phone.md): COLOUR-BLIND HELP (the team colours,
## the factions' map colours and the health bars shown in a set told apart by colour-blind players: ColourAccess) and
## TEXT SIZE (menus and the HUD's words: TextScale).
func _access_rows(rows: Array) -> void:
	rows.append(_tag(_choice_row("COLOUR-BLIND HELP", ColourAccess.MODES[Settings.cb_mode], func() -> void:
		Settings.cb_mode = (Settings.cb_mode + 1) % ColourAccess.MODES.size()
		ColourAccess.changed()
		Settings.save_all()
		_access_recolour()
		show_settings()), "cb_mode"))
	rows.append(_hint(["The game's own colours.", "RED-GREEN: for protanopia and deuteranopia. Team colours become blue, orange, white, brown, pink, yellow, sky and black; health bars blue, yellow and orange, striped when low; on the maps the machine is orange and the Brood sky blue.", "BLUE-YELLOW: for tritanopia. Team colours become blue, red, white, amber, black, brown, cyan and magenta; health bars blue, yellow and orange, striped when low."][Settings.cb_mode]))
	var tsr := _row("TEXT SIZE")
	var val := UiStyle.text("%d%%" % Settings.text_size, 17, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, true)
	val.custom_minimum_size.x = 56
	var tss := HSlider.new()
	UiStyle.touch_slider(tss)
	tss.min_value = Settings.TEXT_MIN
	tss.max_value = Settings.TEXT_MAX
	tss.step = 10
	tss.value = Settings.text_size
	tss.custom_minimum_size = Vector2(164, 44)
	var dragging := {"on": false}
	tss.drag_started.connect(func() -> void: dragging["on"] = true)
	tss.value_changed.connect(func(x: float) -> void:
		val.text = "%d%%" % int(x)          # (while dragged: only the number; the page is laid out again on release)
		if not dragging["on"]:
			_access_text(int(x)))
	tss.drag_ended.connect(func(_c: bool) -> void:
		dragging["on"] = false
		_access_text(int(tss.value)))
	tsr.add_child(val)
	tsr.add_child(tss)
	rows.append(_tag(tsr, "text_size"))
	rows.append(_hint("Menus, the campaign and the HUD's words. The HUD's words grow by a part of it; IN-GAME INTERFACE SIZE grows the whole HUD."))


## TEXT SIZE set: every text on screen again (the page is built again so it lays out at the new size).
func _access_text(v: int) -> void:
	v = clampi(v, Settings.TEXT_MIN, Settings.TEXT_MAX)
	if v == Settings.text_size:
		return
	Settings.text_size = v
	Settings.save_all()
	TextScale.apply_all()
	show_settings.call_deferred()


## COLOUR-BLIND HELP changed during a match: the units' and buildings' team colours put on again.
func _access_recolour() -> void:
	if game == null or not is_instance_valid(game):
		return
	for e in game.units + game.buildings:
		if is_instance_valid(e):
			(e as Entity).refresh_cloth()
	if game.hud:
		game.hud.queue_redraw()


func _tag(row: Control, id: String) -> Control:
	row.set_meta("setting", id)
	return row


## A Settings row: the label on the left; the caller adds the control on the right.
func _row(title: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var l := UiStyle.text(title, 19, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.add_child(l)
	return h


## A row whose button steps through choices or opens a page.
func _choice_row(title: String, value: String, cb: Callable) -> HBoxContainer:
	var h := _row(title)
	var b := _button(value, cb)
	b.custom_minimum_size = Vector2(220, 44)
	b.add_theme_font_size_override("font_size", 17)
	b.clip_text = true
	h.add_child(b)
	return h


## A short muted line under a row.
func _hint(t: String) -> Label:
	var l := UiStyle.text(t, 14, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 560
	return l


## FULL SCREEN on a computer (Settings > DISPLAY, F11 or Alt+Enter in the desktop program).
## On the web it runs inside the click's handler (the browser allows full screen only then).
func toggle_window_full() -> void:
	Settings.window_full = not Settings.window_is_full()
	Settings.save_all()
	Settings.apply_window()


## Every unit animation, looped at the game's frame rate (Settings).
func show_anim_viewer() -> AnimViewer:
	var root := _page()
	var av := AnimViewer.new()
	av.back_pressed.connect(func() -> void: show_settings())
	root.add_child(av)
	if av.back_button != null:
		_set_back(av.back_button)       # (qa-click-sweep: Esc did nothing; the phone's back asked to quit the game)
	return av


## THE STILLS VIEWER (still-review, docs/still_review.md): every campaign still to mark (designer only; DevTools).
func show_still_viewer() -> StillViewer:
	if not DevTools.still_viewer():
		return null
	var root := _page()
	var sv := StillViewer.new()
	sv.back_pressed.connect(func() -> void: show_settings())
	root.add_child(sv)
	_set_back(sv.back_button)
	return sv


## Interface layout profiles and hotkeys.
func show_layout() -> void:
	var ed := LayoutEditor.new()
	if _match_settings and game != null:
		_settings_page().add_child(ed)        # (in a match: over the match, BACK returns to the Settings overlay)
	else:
		_clear_ui()
		ui_layer.add_child(ed)
	ed.done.connect(func() -> void: show_settings())


## The music player: how the match playlist is chosen, and every piece to listen to.
## from_menu: opened from the main menu's version line (BACK returns there, not to Settings).
func show_patch_notes(from_menu := false) -> void:
	var root := _page()
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(c)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = 620
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(UiStyle.heading("PATCH NOTES", 36, UiStyle.TRIM))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# fits a phone held sideways too (its screen is less than 380 + the heading + BACK tall)
	var vs := root.get_viewport_rect().size
	scroll.custom_minimum_size.y = clampf(vs.y - 170.0, 160.0, 380.0)
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var cur := PatchNotes.current()
	var entries: Array = [cur]
	for n in PatchNotes.NOTES:
		if n != cur:
			entries.append(n)
	# (qa-click-sweep-2: all ~700 versions as labels took 6-7 s to open; the newest come first and OLDER VERSIONS adds
	# the rest a batch at a time)
	var shown := [0]
	var more: Array = [Callable()]
	var older: Button = _button("OLDER VERSIONS", func() -> void: more[0].call())
	older.custom_minimum_size = Vector2(0, 44)
	var add_batch := func(n: int) -> void:
		var stop := mini(entries.size(), shown[0] + n)
		for i in range(shown[0], stop):
			var e: Dictionary = entries[i]
			var head := Loc.t("VERSION %s%s") % [e["v"], Loc.t("  (THIS VERSION)") if e == cur else ""]
			list.add_child(UiStyle.text(head, 22, UiStyle.TRIM, HORIZONTAL_ALIGNMENT_LEFT))
			for it in PatchNotes.items(e):
				var t := UiStyle.text("•  " + it, 17, UiStyle.TEXT if e == cur else UiStyle.MUTED, HORIZONTAL_ALIGNMENT_LEFT, true)
				t.custom_minimum_size.x = 560
				t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # (one line each ran far off the screen)
				list.add_child(t)
		shown[0] = stop
		if older.get_parent() == list:
			list.move_child(older, -1)
		else:
			list.add_child(older)
		older.visible = shown[0] < entries.size()
	more[0] = func() -> void: add_batch.call(40)
	add_batch.call(15)
	# DOWNLOAD THE GAME (the owner, 2026-11-21 21:29): the site always serves the newest version
	v.add_child(UiStyle.text(Loc.t("DOWNLOAD THE GAME (the newest version)"), 17, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var dl := HBoxContainer.new()
	dl.alignment = BoxContainer.ALIGNMENT_CENTER
	dl.add_theme_constant_override("separation", 10)
	v.add_child(dl)
	var dlw := _button("WINDOWS", func() -> void:
		OS.shell_open(UpdateCheck.file_url("Windows")))
	var dla := _button("ANDROID", func() -> void:
		OS.shell_open(UpdateCheck.file_url("Android")))
	var web := _button("PLAY ON THE WEB", func() -> void:
		OS.shell_open(UpdateCheck.from_site))
	for b in [dlw, dla, web]:
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dl.add_child(b)
	if OS.get_name() == "Android":
		UiStyle.primary(dla)
	elif OS.get_name() == "Windows":
		UiStyle.primary(dlw)
	var back := _button("BACK", func() -> void:
		if from_menu:
			show_menu()
		else:
			show_settings())
	_set_back(back)
	v.add_child(back)


## ACHIEVEMENTS (owner 2026-11-29; scripts/achievements.gd, docs/achievements.md): every one with its badge, name, rule,
## progress and the date earned; a hidden one not earned yet shows "???". from_settings: BACK goes to Settings > OTHER.
func show_achievements(from_settings := false) -> void:
	var root := _page()
	var pc := Settings.pc()
	var m := MarginContainer.new()
	m.name = "AchievementsPage"
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 40 if pc else 16)
	for side in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 18 if pc else 8)
	root.add_child(m)
	var p := PanelContainer.new()
	m.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	v.add_child(top)
	var t := UiStyle.heading("ACHIEVEMENTS", 32, UiStyle.TRIM)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var cnt := UiStyle.text(Loc.t("%d of %d earned") % [Achievements.earned_count(), Achievements.LIST.size()], 16, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_RIGHT, true)
	cnt.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	cnt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(cnt)
	var back := _button("BACK", func() -> void:
		if from_settings:
			show_settings("OTHER")
		else:
			show_menu())
	back.custom_minimum_size = Vector2(150, 46 if pc else 56)
	_set_back(back)
	top.add_child(back)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "AchievementList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	var badge_px := 64.0 if pc else 72.0
	for e in Achievements.LIST:
		var id: String = e["id"]
		var got := Achievements.unlocked(id)
		var secret := bool(e.get("hidden", false)) and not got
		var row := PanelContainer.new()
		row.name = "Ach_" + id
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.16, 0.12, 0.07, 0.85) if got else Color(0.08, 0.07, 0.06, 0.75)
		sb.border_color = UiStyle.TRIM if got else Color(0.35, 0.3, 0.22, 0.6)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(6)
		sb.set_content_margin_all(6)
		row.add_theme_stylebox_override("panel", sb)
		list.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		row.add_child(h)
		var badge := AchBadge.new()
		badge.id = id
		badge.secret = secret
		badge.custom_minimum_size = Vector2(badge_px, badge_px)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(badge)
		var tv := VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 2)
		h.add_child(tv)
		var nm := UiStyle.text("???" if secret else Loc.t(String(e["name"])), 20 if pc else 22, UiStyle.TRIM if got else UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true)
		nm.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		tv.add_child(nm)
		var tx := UiStyle.text(Loc.t("A hidden achievement: it shows itself when you earn it.") if secret else Loc.t(String(e["text"])), 15 if pc else 17, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
		tx.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tx.custom_minimum_size.x = 200
		tv.add_child(tx)
		var side_t := ""
		if got:
			var dt := Time.get_datetime_dict_from_unix_time(Achievements.earned_at(id))
			side_t = Loc.t("EARNED %04d-%02d-%02d") % [int(dt["year"]), int(dt["month"]), int(dt["day"])]
		elif not secret:
			var pr: Array = Achievements.progress(id)
			if not pr.is_empty():
				side_t = Loc.t("%d of %d") % [int(pr[0]), int(pr[1])]
		if side_t != "":
			var st := UiStyle.text(side_t, 15 if pc else 17, UiStyle.TRIM if got else UiStyle.TEXT, HORIZONTAL_ALIGNMENT_RIGHT, true)
			st.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
			st.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			st.custom_minimum_size.x = 110 if pc else 120
			h.add_child(st)


## MAIN MENU PICTURE (owner 2026-11-29; StillGallery): DEFAULT (the battle painting), RANDOM (the default or any
## seen still, a new pick each time the game starts), and every campaign still: the ones seen in the campaign can be
## picked, the rest are black with PLAY THE CAMPAIGN.
func show_menu_pictures() -> void:
	var root := _page()
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 40)
	for side in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 18)
	root.add_child(m)
	var p := PanelContainer.new()
	m.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	v.add_child(top)
	var t := UiStyle.heading("MAIN MENU PICTURE", 32, UiStyle.TRIM)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	var all := StillGallery.all()
	top.add_child(UiStyle.text(Loc.t("%d of %d campaign pictures seen") % [StillGallery.seen_count(), all.size()], 15, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_RIGHT, true))
	var back := _button("BACK", func() -> void: show_settings("DISPLAY"))
	back.custom_minimum_size = Vector2(150, 46)
	_set_back(back)
	top.add_child(back)
	v.add_child(UiStyle.text("Pick the picture behind the main menu. Pictures from the campaign open as you see them in its missions.", 15, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_LEFT))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var grid := HFlowContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	var cell := Vector2(256, 144) if Settings.pc() else Vector2(220, 124)
	var entries: Array = [["", StillGallery.DEFAULT, "DEFAULT"], [StillGallery.RANDOM, "", "RANDOM"]]
	for sp in all:
		entries.append([sp, sp, String(sp).get_file().get_basename().to_upper()])
	for e in entries:
		var key: String = e[0]
		var pic: String = e[1]
		var open: bool = key == "" or key == StillGallery.RANDOM or StillGallery.seen(key)
		var b := Button.new()
		b.custom_minimum_size = cell + Vector2(0, 26)
		b.clip_contents = true
		b.focus_mode = Control.FOCUS_NONE
		var chosen := Settings.menu_picture == key or (key == "" and Settings.menu_picture != StillGallery.RANDOM and not StillGallery.seen(Settings.menu_picture))
		if chosen:
			UiStyle.chosen(b)
		var box := VBoxContainer.new()
		box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		box.offset_left = 4
		box.offset_top = 4
		box.offset_right = -4
		box.offset_bottom = -4
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(box)
		var pane := Control.new()
		pane.custom_minimum_size = cell - Vector2(8, 8)
		pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(pane)
		if open and pic != "" and ResourceLoader.exists(pic):
			var tr := TextureRect.new()
			tr.texture = load(pic)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pane.add_child(tr)
		else:
			var blk := ColorRect.new()
			blk.color = Color(0.02, 0.02, 0.02) if not open else Color(0.12, 0.1, 0.08)
			blk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			blk.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pane.add_child(blk)
			var lt := UiStyle.text("PLAY THE CAMPAIGN" if not open else "A NEW ONE EACH TIME THE GAME STARTS", 15, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
			lt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			lt.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pane.add_child(lt)
		var cap := UiStyle.text(String(e[2]) if open or key == "" else "?", 14, UiStyle.TRIM if chosen else UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER)
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(cap)
		if open:
			b.pressed.connect(func() -> void:
				Settings.menu_picture = key
				Settings.save_all()
				Sfx.play_any(["ui/click", "click"])
				show_menu_pictures())
		else:
			b.disabled = true
			b.tooltip_text = "Play the campaign to see this picture."
		grid.add_child(b)


## The music player. On the main menu: how the match playlist is chosen, the ticks, and every piece to listen to
## (a preview loops). In a match (open_match_music: over the match, playing, spectating or a replay): the same page with
## PREVIOUS / NEXT and the music volume; a piece pressed plays as a picked piece (Music: PICKED-PIECE RULE: to its end,
## then the music follows the match again), the overtures are left out (they belong to the main menu), and BACK goes
## back where it was opened from. Local only: online each player hears their own music.
var _music_scroll := 0                # the list's scroll, kept while the page builds itself again (a tick, a piece)


func show_music() -> void:
	var in_match := _match_settings and game != null
	var keep_scroll := _music_scroll if (_match_music if in_match else _music_page_open()) else 0
	var root: Control
	if in_match:
		root = _settings_page()
		_match_music = true
	else:
		root = _page()
	var vw := get_viewport().get_visible_rect().size.x
	var m := MarginContainer.new()
	m.name = "MusicPlayer"
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 60 if vw >= 1400.0 else 24)
	for side in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 18 if not in_match else 12)
	root.add_child(m)
	var p := PanelContainer.new()
	m.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10 if not in_match else 8)
	p.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	v.add_child(top)
	var t := UiStyle.heading("MUSIC PLAYER", 32, UiStyle.TRIM)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	top.add_child(UiStyle.text("IN A MATCH PLAY", 15, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_RIGHT, true))
	var mb := Button.new()
	mb.text = Music.MODE_NAMES[Music.me.mode]
	mb.custom_minimum_size = Vector2(390, 48)
	mb.add_theme_font_size_override("font_size", 16)
	mb.pressed.connect(func() -> void:
		var i := Music.MODES.find(Music.me.mode)
		Music.me.set_mode(Music.MODES[(i + 1) % Music.MODES.size()])
		Sfx.play_any(["ui/click", "click"])
		show_music())
	top.add_child(mb)
	var now_l := UiStyle.text("", 16, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	now_l.name = "NowPlaying"
	now_l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	var now_text := func() -> String:
		var now := Music.me.now_playing()
		if now != "":
			return Loc.t("Now playing: ") + Loc.t(now)
		return Loc.t("Nothing playing: press a piece or NEXT.") if in_match else Loc.t("Tap a piece to listen.")
	now_l.text = now_text.call()
	v.add_child(now_l)
	if in_match:
		# PREVIOUS · play / pause and the bar · NEXT, then the music volume
		var ctl := HBoxContainer.new()
		ctl.name = "Controls"
		ctl.add_theme_constant_override("separation", 10)
		v.add_child(ctl)
		var pv := _button("PREVIOUS", func() -> void:
			Music.me.prev()
			show_music())
		pv.name = "Previous"
		pv.custom_minimum_size = Vector2(150, 46)
		pv.tooltip_text = "The piece before this one (this one from its start when it has played a while)"
		ctl.add_child(pv)
		var bar := _player_bar()
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ctl.add_child(bar)
		var nx := _button("NEXT", func() -> void:
			Music.me.skip()
			show_music())
		nx.name = "Next"
		nx.custom_minimum_size = Vector2(150, 46)
		nx.tooltip_text = "Back to the music that follows the match, with a new piece"
		ctl.add_child(nx)
		v.add_child(_tag(_volume_row("MUSIC VOLUME", "music"), "music"))
	# THE TICKS (owner 2026-11-29): only ticked pieces play; three quick choices
	var tk := HFlowContainer.new()
	tk.add_theme_constant_override("h_separation", 10)
	tk.add_theme_constant_override("v_separation", 6)
	v.add_child(tk)
	tk.add_child(UiStyle.text("PLAY ONLY THE TICKED PIECES:", 15, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_LEFT, true))
	for c in [["RECOMMENDED", "default"], ["ALL", "all"], ["NONE", "none"]]:
		var which: String = c[1]
		var b := Button.new()
		b.text = c[0]
		b.name = "Ticks_" + which
		b.custom_minimum_size = Vector2(150, 40)
		b.add_theme_font_size_override("font_size", 15)
		b.tooltip_text = {"default": "Every ElevenLabs piece and the best of the rest", "all": "Every piece",
			"none": "Untick everything, then tick the pieces you want"}[which]
		b.pressed.connect(func() -> void:
			Music.me.tick_default(which)
			Sfx.play_any(["ui/click", "click"])
			show_music())
		tk.add_child(b)
	if not in_match:
		v.add_child(_player_bar())
	var scroll := ScrollContainer.new()
	scroll.name = "List"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	scroll.get_v_scroll_bar().value_changed.connect(func(x: float) -> void: _music_scroll = int(x))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 16)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(cols)
	var titles := Music.titles()
	for f in [["crown", "CROWN"], ["brood", "BROOD"], ["clock", "CLOCKWORK"]]:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 6)
		cols.add_child(col)
		var fac := "clockwork" if f[0] == "clock" else String(f[0])
		col.add_child(UiStyle.heading(f[1], 18, UiStyle.accent(fac).lightened(0.35)))
		for stem in Music.all_pieces(f[0]):
			col.add_child(_track_row(stem, titles.get(stem, stem), "battle" if String(stem).contains("_battle") else "peace", in_match))
	if not in_match:
		var ov := VBoxContainer.new()
		ov.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ov.add_theme_constant_override("separation", 6)
		cols.add_child(ov)
		ov.add_child(UiStyle.heading("OVERTURES", 18, UiStyle.TRIM))
		for stem in Music.menu_pieces():
			ov.add_child(_track_row(stem, titles.get(stem, stem), "menu"))
		var camp: Array = Music.campaign_pieces()
		if not camp.is_empty():
			ov.add_child(UiStyle.heading("CAMPAIGN", 18, UiStyle.TRIM))
			for stem in camp:
				ov.add_child(_track_row(stem, titles.get(stem, stem), "menu"))
	var back_text := "BACK"
	if in_match:
		back_text = "BACK TO SETTINGS" if _match_music_from == "settings" else "BACK TO THE MATCH"
	var back := _button(back_text, func() -> void:
		if not in_match:
			Music.me.menu()
			show_settings()
		elif _match_music_from == "settings":
			show_settings("SOUND")
		else:
			close_match_settings())
	back.name = "Back"
	_set_back(back)          # (qa-click-sweep: Esc did nothing here and the phone's back asked to quit the game)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.custom_minimum_size.x = 260
	v.add_child(back)
	(func() -> void:
		if is_instance_valid(scroll):
			scroll.scroll_vertical = keep_scroll).call_deferred()
	if in_match:
		# the piece changes by itself (the fight heats up, a piece ends): the page follows it
		var seen := [Music.me.current_stem()]
		var tm := Timer.new()
		tm.wait_time = 0.5
		tm.autostart = true
		tm.timeout.connect(func() -> void:
			if not is_instance_valid(Music.me) or not _match_music:
				return
			if Music.me.current_stem() != seen[0]:
				seen[0] = Music.me.current_stem()
				show_music())
		v.add_child(tm)


## The main menu's music page is the one showing (its scroll is kept while it builds itself again).
func _music_page_open() -> bool:
	return is_instance_valid(menu) and menu.find_child("MusicPlayer", true, false) != null


## Play / pause and a bar to scrub through the piece that is playing.
func _player_bar() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var pp := Button.new()
	pp.custom_minimum_size = Vector2(110, 44)
	pp.add_theme_font_size_override("font_size", 16)
	h.add_child(pp)
	var bar := HSlider.new()
	UiStyle.touch_slider(bar)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.custom_minimum_size.y = 32
	bar.min_value = 0.0
	bar.step = 0.1
	h.add_child(bar)
	var tl := UiStyle.text("0:00 / 0:00", 16, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_RIGHT, true)
	tl.custom_minimum_size.x = 120
	h.add_child(tl)
	var drag := [false]
	var fmt := func(t: float) -> String: return "%d:%02d" % [int(t) / 60, int(t) % 60]
	var refresh := func() -> void:
		if not is_instance_valid(Music.me):
			return
		var len := Music.me.track_length()
		bar.max_value = maxf(len, 1.0)
		bar.editable = len > 0.0
		if not drag[0]:
			bar.set_value_no_signal(Music.me.track_pos())
		tl.text = "%s / %s" % [fmt.call(bar.value), fmt.call(len)]
		pp.text = "PLAY" if (Music.me.is_paused() or len == 0.0 or not Music.me._a.playing) else "PAUSE"
	pp.pressed.connect(func() -> void:
		if Music.me._a.stream == null:
			return
		Music.me.set_paused(not Music.me.is_paused() if Music.me._a.playing else false)
		refresh.call())
	bar.drag_started.connect(func() -> void: drag[0] = true)
	bar.drag_ended.connect(func(_changed: bool) -> void:
		drag[0] = false
		Music.me.seek_to(bar.value))
	var tm := Timer.new()
	tm.wait_time = 0.25
	tm.autostart = true
	tm.timeout.connect(refresh)
	h.add_child(tm)
	refresh.call()
	return h


## One piece of the music player: its name (pressed: plays it) and its tick. in_match: a picked piece of the match.
func _track_row(stem: String, title: String, mood: String, in_match := false) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var play := Button.new()
	play.text = ("» " if Music.me._current == stem else "") + title
	play.alignment = HORIZONTAL_ALIGNMENT_LEFT
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.custom_minimum_size.y = 46
	play.clip_text = true
	play.add_theme_font_size_override("font_size", 16)
	play.tooltip_text = {"battle": "Battle", "menu": "Main menu"}.get(mood, "Calm")
	if mood == "battle":
		play.add_theme_color_override("font_color", Color(1, 0.75, 0.6))
	if Music.me._current == stem:
		UiStyle.chosen(play)
	play.pressed.connect(func() -> void:
		if in_match:
			Music.me.play_picked(stem)
		else:
			Music.me.preview(stem)
		show_music())
	h.add_child(play)
	if Music.tickable().has(stem):
		var tick := Button.new()
		var on := Music.me.is_enabled(stem)
		tick.text = "√" if on else ""
		tick.custom_minimum_size = Vector2(46, 46)
		if on:
			UiStyle.chosen(tick)
		tick.pressed.connect(func() -> void:
			Music.me.set_enabled(stem, not Music.me.is_enabled(stem))
			show_music())
		h.add_child(tick)
	return h


## A volume bar with a small mute button (a speaker) at its left.
func _volume_row(title: String, which: String) -> Control:
	var h := _row(title)
	var mb := Button.new()
	mb.name = "Mute"
	mb.custom_minimum_size = Vector2(44, 44)
	mb.tooltip_text = Loc.t("Mute / unmute")
	var ic := SpeakerIcon.new()
	ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	mb.add_child(ic)
	var sl := HSlider.new()
	UiStyle.touch_slider(sl)
	sl.min_value = 0.0
	sl.max_value = 1.0
	sl.step = 0.05
	sl.value = Music.me.get_volume(which)
	sl.custom_minimum_size = Vector2(220, 44)
	sl.value_changed.connect(func(v: float) -> void: Music.me.set_volume(which, v))
	var refresh := func() -> void:
		ic.muted = Music.me.is_muted(which)
		ic.queue_redraw()
		sl.modulate.a = 0.45 if ic.muted else 1.0
	refresh.call()
	mb.pressed.connect(func() -> void:
		Music.me.toggle_mute(which)
		Sfx.play_any(["ui/toggle", "ui/click", "click"])
		refresh.call())
	h.add_child(mb)
	h.add_child(sl)
	return h


func _toggle_row(title: String, get_on: Callable, flip: Callable, on_text := "ON", off_text := "OFF") -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var l := UiStyle.text(title, 20, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var b := Button.new()
	b.custom_minimum_size = Vector2(220, 44)
	b.add_theme_font_size_override("font_size", 17)
	b.clip_text = true
	var refresh := func() -> void:
		var on: bool = get_on.call()
		b.text = on_text if on else off_text
		if on:
			UiStyle.chosen(b)
		else:
			for st in ["normal", "hover", "pressed"]:
				b.remove_theme_stylebox_override(st)
	refresh.call()
	b.pressed.connect(func() -> void:
		_web_fullscreen()
		flip.call()
		Sfx.play_any(["ui/toggle", "ui/click", "click"])
		refresh.call())
	h.add_child(b)
	return h


func show_help(section := "BASICS") -> void:
	var root := _page()
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 36 if side in ["left", "right"] else 22)
	root.add_child(m)
	var p := PanelContainer.new()
	m.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	var t := UiStyle.heading("HOW TO PLAY", 34, UiStyle.TRIM)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	for k in HELP:
		var key: String = k
		var b := _button(key, func() -> void: show_help(key))
		b.custom_minimum_size = Vector2(0, 46)
		b.add_theme_font_size_override("font_size", 17)
		if key == section:
			UiStyle.chosen(b, UiStyle.accent(key.to_lower()) if UiStyle.ACCENT.has(key.to_lower()) else UiStyle.TRIM)
		top.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var l := UiStyle.text(Loc.paras(HELP[section]), 20, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(l)
	var back := _button("BACK", func() -> void: show_tutorial())      # (HOW TO PLAY lives on the TUTORIAL page)
	_set_back(back)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.custom_minimum_size.x = 220
	v.add_child(back)


# ------------------------------------------------------------------ skirmish lobby

func show_skirmish() -> void:
	var root := _page()
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		m.add_theme_constant_override("margin_" + side, 30)
	for side in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 16)
	root.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	m.add_child(v)
	# Title and quick set-ups
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	v.add_child(top)
	var t := UiStyle.heading("SANDBOX" if sandbox_lobby else "SKIRMISH", 38, UiStyle.TRIM)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t)
	for preset in ["1v1", "2v2", "3v3", "4v4", "1v2", "1v3", "FFA"]:
		var pr: String = preset
		var b := _button(pr, func() -> void:
			_preset(pr)
			_pool_for_preset(pr)
			_fit_map_to_slots()
			show_skirmish())
		b.custom_minimum_size = Vector2(64, 44)
		b.add_theme_font_size_override("font_size", 17)
		if _current_preset() == pr:
			UiStyle.chosen(b)
		top.add_child(b)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	# Players
	var pp := PanelContainer.new()
	pp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(pp)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	pp.add_child(pv)
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	for col in [["PLAYER", 170], ["FACTION", 190], ["COLOUR", 110], ["PLAN", 150], ["TEAM", 80]]:
		var l := UiStyle.text(col[0], 14, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER, true)
		l.custom_minimum_size.x = col[1]
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_stretch_ratio = col[1] / 100.0
		hdr.add_child(l)
	if lobby["slots"].size() >= 2:
		var gap := Control.new()
		gap.custom_minimum_size.x = 46
		hdr.add_child(gap)
	pv.add_child(hdr)
	var slots: Array = lobby["slots"]
	# the rows scroll when there are more than fit (up to eight players)
	var rows_scroll := ScrollContainer.new()
	rows_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv.add_child(rows_scroll)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows_scroll.add_child(rows)
	for i in slots.size():
		rows.add_child(_slot_row(i))
	if slots.size() < MAX_SLOTS:
		var add := _button("+  ADD PLAYER", func() -> void:
			_add_slot()
			_fit_map_to_slots()
			show_skirmish())
		add.custom_minimum_size = Vector2(0, 46)
		add.add_theme_font_size_override("font_size", 18)
		rows.add_child(add)
	var who_txt := "Same TEAM number = allies.  BRUTAL AI cheats (+50% income) and never lets up."
	if not slots.any(func(s: Dictionary) -> bool: return s["who"] == "you"):
		who_txt = "No YOU in the match: the computer plays every side and you watch."
	var note := UiStyle.text(who_txt, 15, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_LEFT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pv.add_child(note)
	# Map
	var mp := PanelContainer.new()
	mp.custom_minimum_size.x = 300
	body.add_child(mp)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 8)
	mp.add_child(mv)
	mv.add_child(UiStyle.text("MAP", 14, UiStyle.MUTED, HORIZONTAL_ALIGNMENT_CENTER, true))
	# the random pools, then every map by name (with its mode and size), then your own maps
	var ids: Array = []
	for p in MapGen.POOLS:
		ids.append(p[0])
	ids += MapGen.all_ids()
	var own := MapGen.custom_names()
	for n in own:
		ids.append("custom:" + n)
	if not ids.has(lobby["map"]):
		lobby["map"] = _preset_pool(_current_preset())
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 6)
	mv.add_child(mrow)
	var prev := _button("<", func() -> void:
		_pick_map(ids[(ids.find(lobby["map"]) - 1 + ids.size()) % ids.size()])
		show_skirmish())
	prev.custom_minimum_size = Vector2(46, 46)
	mrow.add_child(prev)
	var mid: String = lobby["map"]
	var mname := MapGen.label(mid) if MapGen.is_pool(mid) else (mid.substr(7) if mid.begins_with("custom:") else MapGen.display_name(mid))
	var map_opts: Array = []
	for mi in ids:
		if String(mi) == "custom:" + String(own[0] if not own.is_empty() else ""):
			map_opts.append(["- YOUR OWN MAPS -", "", true])
		map_opts.append([MapGen.label(mi), mi, false])
	var ml := _dropdown(mname.to_upper(), 160, map_opts, func(v) -> void: _pick_map(v), 470.0, MapGen.label(mid))
	ml.add_theme_font_size_override("font_size", 18)
	mrow.add_child(ml)
	var nxt := _button(">", func() -> void:
		_pick_map(ids[(ids.find(lobby["map"]) + 1) % ids.size()])
		show_skirmish())
	nxt.custom_minimum_size = Vector2(46, 46)
	mrow.add_child(nxt)
	var prv := MapPreview.new()
	prv.map_id = mid
	prv.slots = slots
	prv.custom_minimum_size = Vector2(270, 190)
	prv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mv.add_child(prv)
	var desc := ""
	if MapGen.is_pool(mid):
		desc = MapGen.pool_desc(mid, slots.size())
	elif mid.begins_with("custom:"):
		var cd := MapGen.load_custom(mid.substr(7))
		var cs := MapGen.custom_size(cd)
		desc = Loc.t("Your map: %s, %dx%d, %d start spots.  %s.  %s") % [MapGen.custom_mode(cd), cs.x, cs.y,
			(cd.get("starts", []) as Array).size(), _biome(String(cd.get("biome", "grass"))),
			Loc.t("Passed the editor's CHECK.") if bool(cd.get("checked", false)) else Loc.t("Not checked, or CHECK found problems.")]
	elif MapData.NAMED.has(mid):
		var sz := MapGen.size_of(mid)
		desc = Loc.t("%s, %dx%d, up to %d players. %s  %s.") % [MapGen.mode_of(mid), sz.x, sz.y, MapGen.max_players(mid),
			Loc.t(String(MapData.NAMED[mid].get("about", ""))), _biome(MapGen.biome_of(mid))]
	else:
		desc = Loc.t({"crossroads": "Open ground around a central hill.", "highlands": "Main bases on high ground, one ramp down.",
			"rivers": "Rivers you can only cross at the fords."}[MapGen.MAPS[mid][1]])
		desc += Loc.t("  110x80, up to 4 players.  ") + _biome(String(MapGen.MAPS[mid][2])) + "."
	var dl := UiStyle.text(desc, 15, UiStyle.MUTED)
	dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mv.add_child(dl)
	# Bottom row
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var back := _button("BACK", func() -> void:
		_save_lobby()
		if sandbox_lobby:
			sandbox_lobby = false
			show_editor_menu()
		else:
			show_menu())
	_set_back(back)
	back.custom_minimum_size = Vector2(200, 60)
	row.add_child(back)
	var problem := _lobby_problem()
	var watch := not slots.any(func(s: Dictionary) -> bool: return s["who"] == "you")
	var go := _button("WATCH" if watch else "START", func() -> void:
		_save_lobby()
		Sfx.play_any(["ui/start_match"])
		var cfg := lobby.duplicate(true)
		cfg["sandbox"] = sandbox_lobby
		start(cfg))
	go.custom_minimum_size = Vector2(300, 60)
	go.add_theme_font_size_override("font_size", 28)
	UiStyle.primary(go)
	go.disabled = problem != ""
	row.add_child(go)
	if problem != "":
		row.add_child(UiStyle.text(problem, 16, UiStyle.BAD))


func _slot_row(i: int) -> Control:
	var sl: Dictionary = lobby["slots"][i]
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var colour: Color = Defs.colour_of(int(sl["colour"]))
	# who
	var who_opts: Array = []
	for w in WHO:
		var taken := false
		for j in lobby["slots"].size():
			if j != i and lobby["slots"][j]["who"] == "you":
				taken = true
		if w == "you" and taken:
			continue
		who_opts.append([WHO_LABEL[w], w, false])
	var who := _dropdown(WHO_LABEL[sl["who"]], 170, who_opts, func(v) -> void: sl["who"] = v)
	if sl["who"] == "brutal":
		who.add_theme_color_override("font_color", UiStyle.BAD)
	elif sl["who"] == "you":
		who.add_theme_color_override("font_color", Color(1, 0.9, 0.55))
	h.add_child(who)
	# faction
	var f: String = Defs.base_faction(String(sl["faction"]))
	sl["faction"] = f        # (a slot kept from before 0.18.0 may still say "brood_new": the Brood)
	var fac_opts: Array = []
	for ff in FACS:
		fac_opts.append([Defs.faction_label(ff).to_upper(), ff, false])
	var fb := _dropdown(Defs.faction_label(f).to_upper(), 190, fac_opts, func(v) -> void: sl["faction"] = v)
	if f != "random":
		fb.icon = _faction_icon(Defs.base_faction(f))
		fb.expand_icon = false
		fb.add_theme_constant_override("icon_max_width", 30)
		fb.add_theme_color_override("font_color", UiStyle.accent(Defs.base_faction(f)).lightened(0.4))
	h.add_child(fb)
	# colour
	var col_opts: Array = []
	for c in [Defs.COLOUR_FITS_MAP, Defs.COLOUR_RANDOM] + range(Defs.PALETTE.size()):
		col_opts.append([Defs.colour_name(int(c)).to_upper(), int(c), int(c) >= 0 and _colour_taken(int(c), i)])
	var cb := _dropdown(Defs.colour_name(int(sl["colour"])).to_upper(), 110, col_opts, func(v) -> void: sl["colour"] = v)
	for st in ["normal", "hover", "pressed"]:
		cb.add_theme_stylebox_override(st, UiStyle.box(colour.darkened(0.25 if st == "normal" else 0.1), Color(1, 1, 1, 0.5 if st == "normal" else 0.9), 2))
	cb.add_theme_color_override("font_color", Color(1, 1, 1))
	cb.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	h.add_child(cb)
	# strategy (computer players)
	if sl["who"] != "you":
		var opts: Array = ["random"] + AI.lobby_plans(f)
		if not opts.has(String(sl.get("strategy", "balanced"))):
			sl["strategy"] = "balanced"         # (a plan of another faction, kept from before the faction changed)
		var st: String = String(sl.get("strategy", "balanced"))
		var st_opts: Array = []
		for o in opts:
			st_opts.append(["RANDOM PLAN" if o == "random" else String(AI.STRATEGIES[o]["name"]).to_upper(), o, false])
		var sb := _dropdown("RANDOM PLAN" if st == "random" else String(AI.STRATEGIES[st]["name"]).to_upper(), 150, st_opts, func(v) -> void: sl["strategy"] = v)
		sb.tooltip_text = "How this computer player plays. The list shows the plans of this player's faction."
		if st == "optimal":
			sb.tooltip_text = AI.OPTIMAL_TIP
		h.add_child(sb)
	else:
		var sp := Control.new()
		sp.custom_minimum_size.x = 150
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp.size_flags_stretch_ratio = 1.5
		h.add_child(sp)
	# team
	var team_opts: Array = []
	for k in MAX_SLOTS:
		team_opts.append([Loc.t("TEAM %d") % (k + 1), k, false])
	var tb := _dropdown(str(int(sl["side"]) + 1), 80, team_opts, func(v) -> void: sl["side"] = v)
	tb.add_theme_font_size_override("font_size", 22)      # (the bold font: it has the arrow)
	h.add_child(tb)
	# (PRACTICE ALONE, owner 2026-12-10: the last computer can go too, leaving you on your own to train a build order)
	if lobby["slots"].size() > 2 or (lobby["slots"].size() == 2 and sl["who"] != "you"):
		var x := _button("×", func() -> void:
			lobby["slots"].remove_at(i)
			_fit_map_to_slots()
			show_skirmish())
		x.custom_minimum_size = Vector2(46, 58)
		h.add_child(x)
	elif lobby["slots"].size() >= 2:
		var xg := Control.new()
		xg.custom_minimum_size.x = 46      # (your row, with no ×: the columns stay lined up)
		h.add_child(xg)
	return h


## A button that opens a list to pick from (big rows, easy to tap). items: [label, value, disabled].
func _dropdown(text: String, w: float, items: Array, pick: Callable, list_w := 240.0, current := "", after := Callable()) -> Button:
	var b := Button.new()
	b.text = text + "  ▼"
	b.add_theme_font_override("font", UiStyle.bold_font())     # (it has the arrow; the title font doesn't)
	b.custom_minimum_size = Vector2(w, 58)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_stretch_ratio = w / 100.0
	b.add_theme_font_size_override("font_size", 18)
	b.clip_text = true
	# a long label (RANDOM 2V2 MAP, a Portuguese faction name) was cut off with its arrow on a
	# narrow column: the text shrinks (down to 12) until it fits the button
	b.resized.connect(func() -> void:
		var f: Font = b.get_theme_font("font")
		# (the room inside the button's own frame, and the text as shown, translated: QA 2026-11-08, PINEWALL MARCHES
		# and THE SUNDERED REALM lost their arrow)
		var st: StyleBox = b.get_theme_stylebox("normal")
		var room := b.size.x - (st.get_margin(SIDE_LEFT) + st.get_margin(SIDE_RIGHT) + 6.0 if st else 24.0)
		var shown := b.atr(b.text)
		var fs := 18
		while fs > 10 and f.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
			fs -= 1
		if b.get_theme_font_size("font_size") != fs:
			b.add_theme_font_size_override("font_size", fs))
	b.pressed.connect(func() -> void:
		_web_fullscreen()
		Sfx.play_any(["ui/click", "click"])
		_open_list(b, current if current != "" else text, items, pick, list_w, after)
	)
	return b


## The list a dropdown opens: big rows in the menu's own layer (not a separate popup
## window, which froze on some Android phones). A tap outside closes it.
var _list_shade: Control = null      # the dropdown list open now (_open_list): Esc / back closes it first


func _open_list(b: Button, current: String, items: Array, pick: Callable, min_w := 240.0, after := Callable()) -> void:
	var shade := Control.new()
	_list_shade = shade
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.35)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.add_child(bg)
	shade.gui_input.connect(func(e: InputEvent) -> void:
		if (e is InputEventMouseButton and e.pressed) or (e is InputEventScreenTouch and e.pressed):
			shade.queue_free())
	var panel := PanelContainer.new()
	panel.theme = UiStyle.theme()
	panel.add_theme_stylebox_override("panel", UiStyle.box(Color(0.08, 0.07, 0.055, 0.97), UiStyle.TRIM, 2, 8, 8.0))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	var cur_row: Control = null
	for it in items:
		var row := Button.new()
		if String(it[0]).to_upper() == current.to_upper():
			cur_row = row
		row.text = ("√  " if String(it[0]).to_upper() == current.to_upper() else "     ") + String(it[0])
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.custom_minimum_size = Vector2(0, 52)
		row.add_theme_font_size_override("font_size", 22)
		row.disabled = bool(it[2])
		var val = it[1]
		row.pressed.connect(func() -> void:
			shade.queue_free()
			pick.call(val)
			Sfx.play_any(["ui/click", "click"])
			if after.is_valid():
				after.call()      # (the online room redraws itself)
			else:
				show_skirmish())
		v.add_child(row)
	shade.add_child(panel)
	ui_layer.add_child(shade)
	# below the button if it fits, else above; never off the screen
	var vs := get_viewport().get_visible_rect().size
	var r := b.get_global_rect()
	var w := minf(maxf(r.size.x, min_w), vs.x - 20.0)
	var h := minf(items.size() * 56.0 + 20.0, vs.y - 20.0)
	var y := r.end.y + 4.0
	if y + h > vs.y - 10.0:
		y = maxf(10.0, r.position.y - h - 4.0) if r.position.y - h - 4.0 >= 10.0 else maxf(10.0, vs.y - 10.0 - h)
	panel.position = Vector2(clampf(r.position.x, 10.0, vs.x - w - 10.0), y)
	panel.size = Vector2(w, h)
	scroll.custom_minimum_size = Vector2(w - 20.0, h - 20.0)
	if cur_row:
		# a long list (the maps) opens with the current choice in view
		(func() -> void:
			await get_tree().process_frame
			if is_instance_valid(scroll) and is_instance_valid(cur_row):
				scroll.ensure_control_visible(cur_row)).call()


## A button that steps through options: click/tap = next; right click = previous.
func _cycle(text: String, w: float, step: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, 58)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_stretch_ratio = w / 100.0
	b.add_theme_font_size_override("font_size", 18)
	b.clip_text = true
	# a long label (RANDOM 2V2 MAP, a Portuguese faction name) was cut off with its arrow on a
	# narrow column: the text shrinks (down to 12) until it fits the button
	b.resized.connect(func() -> void:
		var f: Font = b.get_theme_font("font")
		# (the room inside the button's own frame, and the text as shown, translated: QA 2026-11-08, PINEWALL MARCHES
		# and THE SUNDERED REALM lost their arrow)
		var st: StyleBox = b.get_theme_stylebox("normal")
		var room := b.size.x - (st.get_margin(SIDE_LEFT) + st.get_margin(SIDE_RIGHT) + 6.0 if st else 24.0)
		var shown := b.atr(b.text)
		var fs := 18
		while fs > 10 and f.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
			fs -= 1
		if b.get_theme_font_size("font_size") != fs:
			b.add_theme_font_size_override("font_size", fs))
	b.pressed.connect(func() -> void:
		_web_fullscreen()
		step.call(1)
		Sfx.play_any(["ui/click", "click"])
		show_skirmish())
	b.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
			step.call(-1)
			Sfx.play_any(["ui/back", "ui/click", "click"])
			show_skirmish())
	return b


## The map picture with the start spots (the online room uses it too).
func make_map_preview(id: String, slots: Array) -> Control:
	var prv := MapPreview.new()
	prv.map_id = id
	prv.slots = slots
	return prv


## The faction's emblem (owner 2026-11-13: the crown, the gear and the eye of the game icon, art/ui/faction_icons_chatgpt.png),
## else its hall's picture.
func _faction_icon(f: String) -> Texture2D:
	var p := "res://assets/icons/faction_%s.png" % Defs.base_faction(f)
	if ResourceLoader.exists(p):
		return load(p)
	return TeamIcon.of_faction(load("res://assets/icons/%s.png" % Defs.FACTIONS[f].get("card", Defs.FACTIONS[f]["hall"])), f)      # (no owner: the faction's colour)


func _colour_taken(c: int, except: int) -> bool:
	for j in lobby["slots"].size():
		if j != except and int(lobby["slots"][j]["colour"]) == c:
			return true
	return false


func _add_slot() -> void:
	var slots: Array = lobby["slots"]
	var c := 0
	while _colour_taken(c, -1):
		c += 1
	var side := 1
	var used := {}
	for s in slots:
		used[int(s["side"])] = true
	if _current_preset() == "FFA" or used.size() == slots.size():
		side = 0
		while used.has(side):
			side += 1
	slots.append({"who": "normal", "faction": "random", "colour": c, "side": side})


func _preset(p: String) -> void:
	var slots: Array = lobby["slots"]
	var me: Dictionary = slots[0] if not slots.is_empty() else {"who": "you", "faction": "random", "colour": Defs.COLOUR_FITS_MAP, "side": 0}
	var n: int = {"1v1": 2, "2v2": 4, "3v3": 6, "4v4": 8, "1v2": 3, "1v3": 4, "FFA": 4}[p]
	var out: Array = [me]
	for i in range(1, n):
		var prev: Dictionary = slots[i] if i < slots.size() else {"who": "hard", "faction": "random", "colour": Defs.COLOUR_FITS_MAP, "strategy": "random"}
		out.append({"who": "hard" if prev["who"] == "you" else prev["who"], "faction": prev["faction"],
			"colour": int(prev.get("colour", Defs.COLOUR_FITS_MAP)), "side": 1, "strategy": prev.get("strategy", "random")})
	# keep chosen colours unique (fits-map and random ones are picked when the match starts)
	var used := {}
	for i in out.size():
		var c := int(out[i]["colour"])
		if c < 0:
			continue
		if used.has(c):
			out[i]["colour"] = Defs.COLOUR_FITS_MAP
		else:
			used[c] = true
	for i in out.size():
		match p:
			"2v2", "3v3", "4v4":
				out[i]["side"] = 0 if i < n / 2 else 1
			"FFA":
				out[i]["side"] = i
			_:
				out[i]["side"] = 0 if i == 0 else 1
	lobby["slots"] = out


## The random pool that goes with a preset: 1v1 -> random 1v1 maps, 2v2 -> 2v2 maps ... The
## uneven ones and the free-for-all (3 or 4 players) take the 2v2 maps (four starts each).
static func _preset_pool(p: String) -> String:
	return {"1v1": "random_1v1", "2v2": "random_2v2", "3v3": "random_3v3", "4v4": "random_4v4",
		"1v2": "random_2v2", "1v3": "random_2v2", "FFA": "random_2v2"}.get(p, "random_1v1")


## Clicking a preset picks its random pool, unless a map of that very mode is already chosen.
func _pool_for_preset(p: String) -> void:
	var mid: String = lobby["map"]
	if not MapGen.is_pool(mid) and MapGen.mode_of(mid) == p:
		return
	lobby["map"] = _preset_pool(p)


func _current_preset() -> String:
	var slots: Array = lobby["slots"]
	var sides: Array = slots.map(func(s: Dictionary) -> int: return int(s["side"]))
	var n := slots.size()
	var distinct := {}
	for s in sides:
		distinct[s] = true
	if n == 2 and distinct.size() == 2:
		return "1v1"
	if n == 4 and distinct.size() == 4:
		return "FFA"
	if n >= 4 and distinct.size() == 2 and sides.count(sides[0]) * 2 == n:
		return "%dv%d" % [n / 2, n / 2]
	if distinct.size() == 2 and sides.count(sides[0]) == 1:
		return "1v%d" % (n - 1)
	return ""


## A map picked in the lobby: the players are fitted to it. A named map sets up its own
## match (a 2v2 map: four players, two a side, keeping the first players' choices) unless
## the lobby already has its number of players; a classic map takes up to four, a map of
## your own as many as it has start spots. A random pool leaves the players as they are
## and picks, when the match starts, among its maps that hold them all.
func _pick_map(id: String) -> void:
	lobby["map"] = id
	var n: int = lobby["slots"].size()
	if MapGen.is_pool(id):
		return
	if id.begins_with("custom:"):
		# a map with two even teams sets up its match (a 2v2 map: four players, two a
		# side); otherwise the players are trimmed to its start spots
		var st := MapGen.max_players(id)
		var md := MapGen.mode_of(id)
		if n != st and md in ["1v1", "2v2", "3v3", "4v4"]:
			_preset(md)
		while lobby["slots"].size() > maxi(st, 2):
			lobby["slots"].pop_back()
		return
	if MapData.NAMED.has(id):
		if n != MapGen.max_players(id):
			_preset(MapGen.mode_of(id))
	elif n > MapGen.max_players(id):
		_preset("1v1")


## The players changed (a preset, a player added or taken away): a map that no longer
## holds them all gives way to the random pool for that many players.
func _fit_map_to_slots() -> void:
	var mid: String = lobby["map"]
	var n: int = lobby["slots"].size()
	if MapGen.is_pool(mid) or MapGen.max_players(mid) >= n:
		if not (MapGen.is_pool(mid) and MapGen.pool_maps(mid, n).is_empty()):
			return
	lobby["map"] = "random_1v1" if n <= 2 else ("random_2v2" if n <= 4 else ("random_3v3" if n <= 6 else "random_4v4"))


func _lobby_problem() -> String:
	var mid: String = lobby["map"]
	var np: int = lobby["slots"].size()
	if mid.begins_with("custom:"):
		var n := (MapGen.load_custom(mid.substr(7)).get("starts", []) as Array).size()
		if np > n:
			return Loc.t("This map has %d start spots.") % n
	elif MapGen.is_pool(mid):
		if MapGen.pool_maps(mid, np).is_empty():
			return Loc.t("No map in this pool holds %d players.") % np
	elif MapGen.max_players(mid) < np:
		return Loc.t("%s holds %d players.") % [MapGen.display_name(mid), MapGen.max_players(mid)]
	var distinct := {}
	for s in lobby["slots"]:
		distinct[int(s["side"])] = true
	if lobby["slots"].size() == 1 and String(lobby["slots"][0]["who"]) == "you":
		return ""          # PRACTICE ALONE: you and no one else (the match ends when you leave it)
	if distinct.size() < 2:
		return "Everyone is on one team."
	return ""


func _load_lobby() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(Settings.PATH) == OK and cfg.has_section_key("lobby", "setup"):
		var l: Variant = cfg.get_value("lobby", "setup")
		if l is Dictionary and l.has("slots") and (l["slots"] as Array).size() >= 1:
			lobby = l
			if String(lobby.get("map", "")) == "random":
				lobby["map"] = _preset_pool(_current_preset())    # (the old default: all maps)


func _save_lobby() -> void:
	var cfg := ConfigFile.new()
	cfg.load(Settings.PATH)
	cfg.set_value("lobby", "setup", lobby)
	cfg.save(Settings.PATH)


# ------------------------------------------------------------------ helpers

func _clear_ui() -> void:
	for c in ui_layer.get_children():
		c.queue_free()


func _theme() -> Theme:
	return UiStyle.theme()


func _label(t: String, sz: int, col := Color.WHITE, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	return UiStyle.text(t, sz, col, align)


func _button(t: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(0, 56)
	b.pressed.connect(func() -> void:
		_web_fullscreen()
		Sfx.play_any(["ui/click", "click"])
		cb.call())
	if Settings.pc():
		b.mouse_entered.connect(func() -> void: Sfx.play_any(["ui/hover"], Vector2.INF, -8.0))
	if t == "BACK" or t.begins_with("BACK TO") or t.begins_with("‹ BACK"):
		UiStyle.back(b)      # (every way back is red: the owner 2026-11-28)
	return b


## Biome names that capitalize() would spell wrong (Act 2's Brazil keeps its accents).
const BIOME_WORDS := {"varzea": "Várzea", "sertao": "Sertão"}


## "desert+marsh" -> "Desert & Marsh" in the game language.
func _biome(b: String) -> String:
	var parts: PackedStringArray = []
	for x in b.split("+"):
		parts.append(Loc.t(String(BIOME_WORDS.get(x, x.capitalize()))))
	return " & ".join(parts)


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


## A left click or a tap (released) on a control.
func _is_click(ev: InputEvent) -> bool:
	if ev is InputEventMouseButton:
		return ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed
	if ev is InputEventScreenTouch:
		return not ev.pressed
	return false


## THE STUDIO (the owner, 2026-11-21 21:29): a click on Salgarellius Catholic Games (its logo or its line) shows the logo
## big over the menu with the Discord invite (JOIN THE DISCORD opens it; the link can be copied); a click outside closes.
func _studio_box(root: Control) -> void:
	if root.has_node("StudioBox"):
		return
	var dim := ColorRect.new()
	dim.name = "StudioBox"
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(c)
	var p := PanelContainer.new()
	c.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(v)
	var vs := root.get_viewport_rect().size
	var logo_tex: Texture2D = load("res://assets/ui/logo_salgarellius.png")
	if logo_tex != null:
		var logo := TextureRect.new()
		logo.texture = logo_tex
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var lh := clampf(vs.y - 260.0, 140.0, 360.0)
		logo.custom_minimum_size = Vector2(minf(lh * logo_tex.get_width() / float(logo_tex.get_height()), vs.x - 120.0), lh)
		logo.pivot_offset = logo.custom_minimum_size * 0.5
		logo.scale = Vector2(0.35, 0.35)
		v.add_child(logo)
		var tw := logo.create_tween()
		tw.tween_property(logo, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var h := UiStyle.heading("Salgarellius Catholic Games", 26, UiStyle.TRIM)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h)
	var link := LineEdit.new()
	link.text = UpdateCheck.DISCORD
	link.editable = false
	link.alignment = HORIZONTAL_ALIGNMENT_CENTER
	link.custom_minimum_size = Vector2(360, 40)
	link.add_theme_font_size_override("font_size", 18)
	v.add_child(link)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var join := _button("JOIN THE DISCORD", func() -> void:
		OS.shell_open(UpdateCheck.DISCORD))
	UiStyle.primary(join)
	join.custom_minimum_size = Vector2(220, 50)
	row.add_child(join)
	var copy := _button("COPY LINK", func() -> void:
		DisplayServer.clipboard_set(UpdateCheck.DISCORD))
	copy.custom_minimum_size = Vector2(160, 50)
	row.add_child(copy)
	var close := _button("CLOSE", func() -> void:
		dim.queue_free())
	close.custom_minimum_size = Vector2(140, 50)
	row.add_child(close)
	dim.gui_input.connect(func(ev: InputEvent) -> void:
		if _is_click(ev):
			dim.queue_free())


## The new-version box over the main menu: what's out, DOWNLOAD (opens the site's file in the browser) and LATER.
var _main_page: Control = null     # the main menu page now on screen (the new-version box goes on it)


## The site's answer is in: the box on the main menu if it is the page on screen now (else the next show_menu shows it).
func update_answer() -> void:
	if UpdateCheck.show_box(version) and game == null and is_instance_valid(_main_page) and _main_page == menu \
			and _main_page.is_inside_tree() and _main_page.get_node_or_null("UpdateBox") == null:
		_update_box(_main_page)


func _update_box(root: Control) -> void:
	# a dim layer: the box is in front of the menu (a tap on the menu behind does nothing until it is closed)
	var c := ColorRect.new()
	c.name = "UpdateBox"
	c.color = Color(0, 0, 0, 0.55)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(c)
	c.move_to_front.call_deferred()        # (over the flags and the corner, added after it)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.add_child(cc)
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(440, 0)
	cc.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	var h := UiStyle.heading(Loc.t("A NEW VERSION IS OUT"), 30, UiStyle.TRIM)
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(h)
	var msg := "Version %s is out (you have %s). Download it and install it over this app to update." if OS.get_name() == "Android" else "Version %s is out (you have %s). Download it and replace this copy to update."
	if OS.has_feature("web"):
		msg = "Version %s is out (you have %s). Reload the page to play it."
	var t := UiStyle.text(Loc.t(msg) % [UpdateCheck.latest, version], 18, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(400, 0)
	v.add_child(t)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	# the links (owner 2026-12-01: "a new version is out, with the links"): this system's file first and lit
	for opt in [["WINDOWS", "Windows"], ["ANDROID", "Android"]]:
		var sys: String = opt[1]
		var b := _button(opt[0], func() -> void: OS.shell_open(UpdateCheck.file_url(sys)))
		b.custom_minimum_size = Vector2(150, 50)
		if OS.get_name() == sys:
			UiStyle.primary(b)
			row.add_child(b)
			row.move_child(b, 0)
		else:
			row.add_child(b)
	var web: Button
	if OS.has_feature("web"):
		# in the browser the page itself is the old copy: the site's root clears the old copies and opens the newest
		web = _button("RELOAD THE PAGE", func() -> void:
			JavaScriptBridge.eval("location.href = %s;" % JSON.stringify(UpdateCheck.from_site + "?t=%d" % Time.get_unix_time_from_system())))
		UiStyle.primary(web)
	else:
		web = _button("PLAY ON THE WEB", func() -> void: OS.shell_open(UpdateCheck.from_site))
	web.custom_minimum_size = Vector2(190, 50)
	row.add_child(web)
	if OS.has_feature("web"):
		row.move_child(web, 0)
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	row2.add_theme_constant_override("separation", 12)
	v.add_child(row2)
	var notes := _button("PATCH NOTES", func() -> void:
		UpdateCheck.dismissed = true
		show_patch_notes(true))
	notes.custom_minimum_size = Vector2(170, 46)
	row2.add_child(notes)
	var later := _button("LATER", func() -> void:
		UpdateCheck.dismissed = true
		c.queue_free())
	later.custom_minimum_size = Vector2(140, 46)
	row2.add_child(later)
	p.custom_minimum_size = Vector2(560, 0)


## The language picker in the top-right corner of a menu page (the first-run device page).
func _corner_flags(root: Control, reload: Callable) -> void:
	var p := LangPicker.make(reload, Vector2(54, 36))
	p.name = "LangPicker"
	p.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.offset_left = -14 - p.custom_minimum_size.x
	root.add_child(p)


# ------------------------------------------------------------------ backdrop

## The menu background: a strip of countryside with each faction's hall and a slow
## procession of its soldiers, under a dark vignette.
class MenuBackdrop extends Control:
	## The three realms side by side, each slowly panning over its painting; every so often
	## one of them comes forward and fills the screen for a while.
	var t := 0.0
	var _art: Array = []
	const REALMS := ["crown", "clockwork", "brood"]
	const HOLD := 9.0          # seconds the triptych holds, then one realm takes the screen

	## THE BATTLE PAINTING (the owner's oil painting, 2026-10-31): one fixed picture, no panning; the old
	## triptych only when it is missing
	var _battle: Texture2D = null
	## THE MAIN MENU (the owner, 2026-10-31): the painting covers the screen, a soft dark glow in its top-left
	## sky behind the menu column (_draw_sky). Off: the other pages (the painting under a darker shade).
	var sky := false:
		set(v):
			sky = v
			queue_redraw()
	var _glow: GradientTexture2D

	func _ready() -> void:
		var bp := StillGallery.current()      # (the battle painting, or the player's pick: Settings > MAIN MENU PICTURE)
		_battle = load(bp) if ResourceLoader.exists(bp) else null
		for r in REALMS:
			var p := "res://assets/menu/%s.png" % r
			_art.append(load(p) if ResourceLoader.exists(p) else null)

	func _process(delta: float) -> void:
		if _battle != null:
			return          # (a still picture: drawn again only when the window changes size)
		t += delta
		queue_redraw()

	## Draw `tex` to cover `r`, panning top-to-bottom with phase `ph`.
	func _cover(tex: Texture2D, r: Rect2, ph: float, zoom := 1.0, alpha := 1.0) -> void:
		if tex == null:
			return
		var ts := tex.get_size()
		var sc := maxf(r.size.x / ts.x, r.size.y / ts.y) * zoom
		var src_size := r.size / sc
		var free := ts - src_size
		var pan := 0.5 - 0.5 * cos(ph)            # 0..1..0
		var src := Rect2(Vector2(free.x * 0.5, free.y * pan), src_size)
		draw_texture_rect_region(tex, r, src, Color(1, 1, 1, alpha))

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UiStyle.BG)
		if _battle != null:
			var ts := _battle.get_size()
			# fixed, covering the screen, centred (cut at the sides or top and bottom as the screen's shape needs)
			var sc := maxf(size.x / ts.x, size.y / ts.y)
			var src_size := size / sc
			draw_texture_rect_region(_battle, Rect2(Vector2.ZERO, size), Rect2((ts - src_size) * 0.5, src_size))
			if sky:
				_draw_sky()
				return
			_shade(false)
			return
		var n := _art.size()
		if n == 0:
			return
		# cycle: triptych (HOLD s) -> realm 1 full (HOLD s) -> triptych -> realm 2 full ...
		var cyc := HOLD * 2.0
		var k := int(t / cyc)
		var in_cyc := fmod(t, cyc)
		var focus := k % n
		var f := smoothstep(HOLD - 1.5, HOLD + 0.5, in_cyc) * (1.0 - smoothstep(cyc - 2.0, cyc, in_cyc))
		var col_w := size.x / n
		for i in n:
			var r := Rect2(Vector2(i * col_w, 0), Vector2(col_w + 1, size.y))
			_cover(_art[i], r, t * 0.05 + i * 2.1, 1.08 + 0.04 * sin(t * 0.07 + i), 1.0 - f * 0.85)
			# the gold seams between the panels
			if i > 0:
				draw_rect(Rect2(i * col_w - 1, 0, 3, size.y), Color(0.79, 0.64, 0.29, 0.7 * (1.0 - f)))
		if f > 0.0:
			_cover(_art[focus], Rect2(Vector2.ZERO, size), t * 0.04, 1.0 + 0.06 * f, f)
		_shade()

	## The main menu: a soft dark glow from the top-left corner (behind the title and the buttons), a light one in
	## the bottom-right corner (behind the version) and a faint one top-right (the flags).
	func _draw_sky() -> void:
		if _glow == null:
			var g := Gradient.new()
			g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
			g.colors = PackedColorArray([Color(0.03, 0.02, 0.02, 0.62), Color(0.03, 0.02, 0.02, 0.38), Color(0.03, 0.02, 0.02, 0.0)])
			_glow = GradientTexture2D.new()
			_glow.gradient = g
			_glow.fill = GradientTexture2D.FILL_RADIAL
			_glow.fill_from = Vector2(0.0, 0.0)
			_glow.fill_to = Vector2(1.0, 0.0)
			_glow.width = 256
			_glow.height = 256
		var r := Rect2(Vector2.ZERO, Vector2(maxf(size.x * 0.5, 560.0), maxf(size.y * 0.85, 520.0)))
		draw_texture_rect(_glow, r, false)
		draw_set_transform(size, 0.0, Vector2(-1, -1))           # (mirrored into the bottom-right corner)
		draw_texture_rect(_glow, Rect2(0, 0, 360, 90), false, Color(1, 1, 1, 0.8))
		draw_set_transform(Vector2(size.x, 0), 0.0, Vector2(-1, 1))  # (the top-right corner)
		draw_texture_rect(_glow, Rect2(0, 0, 260, 70), false, Color(1, 1, 1, 0.6))
		draw_set_transform(Vector2.ZERO)

	## The dark band behind the menu column and the vignettes over the picture.
	func _shade(band := true) -> void:
		# a dark band behind the menu column, fading to the right (not over the battle painting: the menu sits in
		# the middle and the band hid the Crown's side)
		var w := size.x * 0.6 if band else 0.0
		var dark := Color(0.04, 0.03, 0.02, 0.88)
		var clear := Color(0.04, 0.03, 0.02, 0.0)
		if band:
			draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, size.y), Vector2(0, size.y)]),
				PackedColorArray([dark, clear, clear, dark]))
		# vignette top and bottom
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, 90), Vector2(0, 90)]),
			PackedColorArray([Color(0, 0, 0, 0.55), Color(0, 0, 0, 0.55), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
		draw_polygon(PackedVector2Array([Vector2(0, size.y - 120), Vector2(size.x, size.y - 120), Vector2(size.x, size.y), Vector2(0, size.y)]),
			PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.6), Color(0, 0, 0, 0.6)]))
		draw_rect(Rect2(0, 0, size.x, 5), Color(0.79, 0.64, 0.29, 0.55))
		draw_rect(Rect2(0, size.y - 5, size.x, 5), Color(0.79, 0.64, 0.29, 0.55))


## (The map picture is scripts/ui/map_preview.gd, MapPreview: the map's real minimap, job map-previews.)

# ------------------------------------------------------------------ rotate your phone

var _rotate: Control


func _make_rotate_overlay() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_rotate = Control.new()
	_rotate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rotate.mouse_filter = Control.MOUSE_FILTER_STOP
	_rotate.visible = false
	layer.add_child(_rotate)
	var bg := ColorRect.new()
	bg.color = Color("#0d110e")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rotate.add_child(bg)
	var icon := RotateIcon.new()
	icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	icon.position = Vector2(-120, -300)
	icon.custom_minimum_size = Vector2(240, 240)
	icon.scale = Vector2(2, 2)
	icon.position = Vector2(-240, -360)
	_rotate.add_child(icon)
	var l := _label("Turn your phone sideways", 72)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	l.position = Vector2(-300, 40)
	l.custom_minimum_size = Vector2(600, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rotate.add_child(l)
	var l2 := _label("This game plays in landscape.", 40, Color(1, 1, 1, 0.6))
	l2.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	l2.position = Vector2(-300, 250)
	l2.custom_minimum_size = Vector2(600, 0)
	_rotate.add_child(l2)


var _rotate_paused := false


var _save_t := 0.0
var _save_pf := -1
var _save_job: SaveGame.SaveJob = null
var _save_path := SaveGame.PATH       # (where the save being written goes: a campaign mission has its own, MissionSave)
var _f11_hint: PanelContainer
var _f11_t := 0.0


## Autosave the match every 15 s (and the log with it), so closing the game loses nothing. `steps`: the periodic
## one, written over a few frames (SaveGame.begin: the state is taken at once, its text is written a hundred units a
## frame, on frames without a game tick when there are some); any other (leaving, the window losing focus) at once.
func _autosave(steps := false) -> void:
	_save_job = null                      # (one at once replaces one still being written)
	# (the owner 2026-12-06: a match between computers you were watching can be CONTINUEd too; not in tool and test runs)
	var demo_off := game != null and game.demo and (not OS.get_cmdline_user_args().is_empty() or DisplayServer.get_name() == "headless" or game.replay != null or game.net_watch)
	if game == null or game.over or demo_off or game.edit_mode or ww_battle != null:
		return                            # (a world war's battle is no skirmish to CONTINUE: the war keeps it, WWBattle)
	_save_path = SaveGame.PATH
	if game.mission and MissionSave.can_save(game):
		# a CAMPAIGN MISSION (player-comforts): its own save, not the skirmish's autosave (CONTINUE on the mission's card)
		_save_path = MissionSave.path(game.mission.id)
	elif game.net or game.mission:
		# an online match, a lesson or an online mission can't be continued (no save), but its log is kept as it goes, like
		# any match's
		if game.mlog:
			_write_log("user://logs/unfinished.txt", game.mlog.text())
		return
	var pt := Time.get_ticks_usec()
	var cfg := last_cfg.duplicate(true)
	cfg.erase("resume")
	print("[save] %d:%02d  %d units, %d buildings  mem %d MB" % [int(game.clock) / 60, int(game.clock) % 60, game.units.size(), game.buildings.size(), int(OS.get_static_memory_usage() / 1048576)])
	if steps:
		_save_job = SaveGame.begin(game, cfg)
		Prof.add("autosave/begin", pt)
		Prof.add("autosave", pt)
		if _save_job != null:
			_save_job.defer_write = true     # (written off the main thread: _save_step)
			return
	else:
		SaveGame.save(game, cfg, _save_path)
	_save_done(pt)


## The periodic autosave's next step (a hundred units' text); once written, the log with it.
func _save_step() -> void:
	var pt := Time.get_ticks_usec()
	if _save_job.step():
		var text: String = _save_job.text
		_save_job = null
		Prof.add("autosave/final", pt)
		# (the save and the log are written on a worker thread: a busy phone's storage can stall a write for a tenth
		# of a second; the log's text is taken now, on this thread)
		var pl := Time.get_ticks_usec()
		var log_text: String = game.mlog.text() if game and game.mlog else ""
		SaveGame.write_async(text, func() -> void:
			if log_text != "":
				_write_log("user://logs/unfinished.txt", log_text), _save_path)
		Prof.add("autosave/log", pl)
		Prof.add("autosave", pt)
		print("[save] done")
	else:
		Prof.add("autosave/step", pt)
		Prof.add("autosave", pt)


func _save_done(pt: int) -> void:
	if game and game.mlog:
		var pl := Time.get_ticks_usec()
		_write_log("user://logs/unfinished.txt", game.mlog.text())
		Prof.add("autosave/log", pl)
	Prof.add("autosave", pt)
	print("[save] done")


func _notification(what: int) -> void:
	# the phone's back (project setting quit_on_go_back is off): back one menu level; on the top row, or in a
	# match, the app closes as before
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if ask_open():
			_ask.queue_free()        # (a question open: back says NO)
			return
		if _match_settings and is_instance_valid(_esc_button) and _esc_button.is_visible_in_tree():
			_esc_button.pressed.emit()        # (Settings or the music player over a match: back to where it came from)
			return
		if not menu_back():
			ask("Quit the game?", "YES, QUIT", func() -> void: quit_game())      # (asked first, the match saved on YES: player-comforts)
		return
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_autosave()
	# (perf-late-brood: in the match log, so a long frame there can be told from the window being moved or put away; an
	# 8-second frame in the owner's game of 2026-11-18 had no part of the game in it)
	if game and is_instance_valid(game) and game.mlog and not game.over:
		if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			game.mlog.add("the game's window lost focus")
		elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
			game.mlog.add("the game's window has focus again")
		elif what == NOTIFICATION_APPLICATION_PAUSED:
			game.mlog.add("the game was put in the background")
	# closed or sent to the background on purpose: not a crash (back in front: running again)
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] and not OS.has_feature("web"):
		DirAccess.remove_absolute(RUNNING)
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		release_cursor_art()          # (the window's close button: the program ends next; see quit_game)
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_mark_running("resumed" if game == null else "resumed a match")
	# online: the app put away (or back): the host pauses the match for everyone meanwhile (NetSession.set_hidden;
	# on the web the page's visibility says it)
	if game and is_instance_valid(game) and game.net and not OS.has_feature("web"):
		if what == NOTIFICATION_APPLICATION_PAUSED:
			game.net.set_hidden(true)
		elif what == NOTIFICATION_APPLICATION_RESUMED:
			game.net.set_hidden(false)


func _process(delta: float) -> void:
	if game and not game.over and not get_tree().paused:
		_save_t += delta
		# (on a frame with no game tick in it, when there is one: a save of a big match takes tens of ms, and
		# on a tick's frame it was a long hitch; the state is the same between ticks)
		var pf := Engine.get_physics_frames()
		var ticked := pf != _save_pf
		_save_pf = pf
		if _save_job != null:
			if not ticked or _save_t >= 0.1:
				_save_step()
		elif _save_t >= 15.0 and (not ticked or _save_t >= 15.1):
			_save_t = 0.0
			_autosave(true)
	_f11_t -= delta
	if _f11_t <= 0.0:
		_f11_t = 0.5
		_update_f11_hint()
	if _rotate == null:
		return
	var vs := get_viewport().get_visible_rect().size
	var portrait := Settings.device == "mobile" and vs.y > vs.x * 1.05
	if portrait != _rotate.visible:
		_rotate.visible = portrait
		# hold the match while the phone is upright (not online: a held host would stop the match for everyone)
		if game and not game.over and not game.net:
			if portrait and not get_tree().paused:
				get_tree().paused = true
				_rotate_paused = true
			elif not portrait and _rotate_paused:
				get_tree().paused = false
				_rotate_paused = false


## Browser on a computer: in the menus (never in a match) a line under the buttons says how
## full screen works: F11 in, F11 again out. (A page can't put the browser in a full screen
## that Esc won't undo, so it's the browser's own.)
func _update_f11_hint() -> void:
	var show := OS.has_feature("web") and Settings.pc() and game == null
	if not show:
		if _f11_hint:
			_f11_hint.visible = false
		return
	if _f11_hint == null:
		var layer := CanvasLayer.new()
		layer.layer = 30
		add_child(layer)
		_f11_hint = PanelContainer.new()
		_f11_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_f11_hint.add_theme_stylebox_override("panel", UiStyle.box(Color(0.105, 0.09, 0.07, 0.75), UiStyle.TRIM, 1, 8, 2.0))
		var l := UiStyle.text("Press F11 to go full screen, and F11 again to leave it", 16, UiStyle.TEXT, HORIZONTAL_ALIGNMENT_CENTER, true)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_f11_hint.add_child(l)
		_f11_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		_f11_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_f11_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_f11_hint.offset_bottom = -3
		layer.add_child(_f11_hint)
	_f11_hint.visible = true


## A phone outline with a turning arrow.
class RotateIcon extends Control:
	var t := 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var a := -PI * 0.5 * clampf(fmod(t, 2.2) / 1.2, 0.0, 1.0)
		draw_set_transform(c, a, Vector2.ONE)
		draw_rect(Rect2(-24, -42, 48, 84), Color(1, 1, 1), false, 4.0)
		draw_circle(Vector2(0, 32), 3, Color(1, 1, 1))
		draw_set_transform(Vector2.ZERO)
		draw_arc(c, 58, -PI * 0.9, -PI * 0.55, 16, Color(1, 0.85, 0.4), 4.0)


# ------------------------------------------------------------------ match

const LEVELS := ["easy", "normal", "hard", "brutal"]
var last_cfg := {}


## Start a match. cfg = {"map": id, "slots": [{"who": "you"|"easy"|"normal"|"hard"|"brutal",
## "faction": name|"random", "colour": palette index, "side": n}, ...]} (2-4 slots).
## With no "you" slot the computer plays every side and you watch.
func start(cfg: Dictionary = {}) -> void:
	menu_group = ""          # (after a match the main menu opens on its top level: menu-groups)
	_clear_ui()
	if game:
		game.queue_free()
	if cfg.is_empty():
		cfg = last_cfg
	var watching := bool(cfg.get("replay", false))     # a replay (start_replay): a puppet fed from the file
	# (a MIXED replay, format 3: the real game runs from its keyframes with the recorded commands: ReplayMix)
	var mixed := watching and ReplayFile.is_mixed(_replay_data)
	var kept_cfg := last_cfg.duplicate(true)
	if not cfg.has("seed"):
		cfg["seed"] = randi()
	cfg = cfg.duplicate(true)
	Defs.cw_roster = (bool(cfg.get("lab", false)) or Settings.cw_lab) if not watching else bool(_replay_data["header"].get("cw_roster", false))      # (the Clockwork roster prototype: off in normal games)
	# TURNING GEARS (the experiment): the match's own rule, from the setting when it starts, kept in its setup (a continued
	# match, an online guest and a replay take it from there; a setup from before it existed: off)
	if not cfg.has("gear_turn") and not watching and not cfg.has("resume"):
		cfg["gear_turn"] = Settings.gear_turn
	Defs.gear_turn = bool(cfg.get("gear_turn", false))
	# GEAR LINKS (docs/clockwork_gear_links.md): the match's own rule, kept in its setup like the turning gears (a setup from
	# before it existed: off; `-- gearlinks:off` turns it off for a study)
	if not cfg.has("gear_links") and not watching and not cfg.has("resume"):
		cfg["gear_links"] = not OS.get_cmdline_user_args().has("gearlinks:off")
	Defs.gear_links = bool(cfg.get("gear_links", false))
	# (THE GROUND SYSTEM and NO FARM/PRESS LIMIT, experiments until 0.38.11, were reverted by the owner 2026-11-15: an old
	# setup's "ground" / "ground_nocap" is ignored, a saved match or replay with them plays the original economy;
	# docs/eco_revert_prologue.md)
	cfg.erase("ground")
	cfg.erase("ground_nocap")
	# (THE MARCHING BAND was an experiment with its own switch until 0.33.0: an old setup's "marching_band" is ignored, the
	# band is always the Crown's now)
	# a random map is picked here (among the pool's maps that hold everyone), so colours can
	# be chosen to suit its ground
	var pool := String(cfg.get("map", "random"))
	if MapGen.is_pool(pool):
		var fit := MapGen.pool_maps(pool, (cfg["slots"] as Array).size())
		if fit.is_empty():
			fit = MapGen.pool_maps("random", (cfg["slots"] as Array).size())
		cfg["map"] = fit[randi() % fit.size()]
	_resolve_colours(cfg)
	last_cfg = cfg.duplicate(true)
	last_cfg.erase("net")
	last_cfg.erase("replay")
	var slots: Array = cfg["slots"]
	var facs: Array = []
	var cols: Array = []
	var sides: Array = []
	var mult: Array = []
	var human := -1
	var top := 0
	for i in slots.size():
		var sl: Dictionary = slots[i]
		var f: String = sl["faction"]
		var picked: String = ["crown", "brood", "clockwork"][randi() % 3] if f == "random" else Defs.base_faction(f)
		last_cfg["slots"][i]["faction"] = picked     # a continued match keeps the same factions
		facs.append(Defs.base_faction(picked))
		cols.append(int(sl["colour"]))
		sides.append(int(sl["side"]))
		var lvl := LEVELS.find(sl["who"])
		mult.append(1.5 if lvl == 3 else float(sl.get("cheat", 1.0)))      # (the campaign's BRUTAL: "cheat")
		if sl["who"] == "you" and human < 0:
			human = i
		top = maxi(top, lvl)
	if watching:
		human = -1                 # (a replay is watched: every side as the computers' matches are)
	game = Game.new()
	game.demo = human < 0
	# (study tools run as their own SceneTree script: their computers never give up; a person watching from the
	#  menu sees the loser say gg and leave, the owner 2026-11-30)
	game.watched = game.demo and not watching and Engine.get_main_loop().get_script() == null
	game.human = maxi(human, 0) if not watching else maxi(int(_replay_data["header"].get("me", 0)), 0)
	game.difficulty = top
	game.factions = facs
	game.colours = cols
	game.sides = sides
	game.income_mult = mult
	game.map_id = cfg.get("map", "random")
	game.sandbox = cfg.get("sandbox", false) and (not watching or mixed)
	game.puppet = (cfg.has("net") and cfg["net"].get("role", "") == "guest") or (watching and not mixed)      # online guest: the host runs the match
	# a CAMPAIGN mission (scripts/campaign/mission_run.gd): it lays out the start, runs the triggers and decides the end
	# (an online guest's only shows what the host's sends; a replay has none)
	var camp: Dictionary = cfg.get("campaign", {})
	if not camp.is_empty() and not watching:
		var mr := MissionRun.new()
		mr.name = "Mission"
		mr.game = game
		mr.setup(Campaign.mission(String(camp.get("mission", ""))), String(camp.get("mode", "solo")), cfg, game.puppet)
		game.mission = mr
		mr.watch_start = (bool(camp.get("watch", false)) and mr.mode == "solo" and not cfg.has("net")) \
			or (bool(camp.get("host_cpu", false)) and cfg.has("net") and not game.puppet)      # (WATCH / the host's computer seat: campaign-watch)
		if mr.mode == "solo" and not bool(mr.data.get("tutorial", false)) and not cfg.has("net"):
			mr.checkpoint_wanted.connect(func(_why: String) -> void: mission_checkpoint())
			if not cfg.has("resume") and not mr.watch_start:      # (WATCH leaves your saves alone: campaign-watch)
				# (the mission begun again from its start: where you left it and its checkpoints belong to the run before;
				# your own SAVE stays: player-comforts)
				MissionSave.clear(mr.id, "auto")
				MissionSave.clear(mr.id, "checkpoint")
	game.process_mode = Node.PROCESS_MODE_PAUSABLE
	if cfg.has("crown_nat"):
		game.set_meta("crown_nat", String(cfg["crown_nat"]))      # (crown-v-brood's corner pocket experiment, CrownSites.corner_on)
	game.rng.seed = int(cfg["seed"])
	_mark_running("match on %s: %s (seed %d)%s" % [game.map_id, " vs ".join(facs), int(cfg["seed"]), " (continued)" if cfg.has("resume") else ""])
	add_child(game)
	if game.mission:
		game.add_child(game.mission)
	print("[match] map ready")
	if watching and game.mlog:
		game.mlog.queue_free()     # (a replay keeps no match log of its own)
		game.mlog = null
	sfx.camera = game.camera
	sfx.game = game
	for t in slots.size():
		if t == human or game.puppet or watching or slots[t]["who"] in ["remote", "script", "pilot"]:      # ("pilot": a campaign room's computer seat, CampaignAutopilot)
			continue         # (a friend online plays that side; a guest's game runs no computers; a campaign's scripted side has none)
		var ai: AI = AIBroodNew.new() if facs[t] == "brood" else (AIClockwork.new() if facs[t] == "clockwork" else (AICrown.new() if facs[t] == "crown" else AI.new()))      # (each faction's own computer: ai_brood_new.gd, ai_clockwork.gd, ai_crown.gd)
		ai.game = game
		ai.team = t
		ai.difficulty = maxi(0, LEVELS.find(slots[t]["who"]))
		var strat: String = String(slots[t].get("strategy", "balanced"))
		var allowed := AI.strategies_for(facs[t])
		if bool(cfg.get("hidden_plans", false)) and AI.strategies_for(facs[t], true).has(strat):
			allowed = allowed + [strat]      # (a coaching tool's hidden plan, the Turret turtle: never a lobby's or RANDOM PLAN's)
		if strat == "random" or not allowed.has(strat):
			strat = "balanced" if strat != "random" else ai.random_plan(allowed)      # (cw-builds-b: a computer may weigh its pick by the matchup)
		ai.strategy = strat
		ai.peaceful = bool(cfg.get("lab", false))     # (the LAB's computer never attacks)
		last_cfg["slots"][t]["strategy"] = strat
		game.add_child(ai)
		game.ais.append(ai)
	if game.mlog:
		var lv := {}
		for t in slots.size():
			if t != human:
				lv[t] = String(slots[t]["who"]).to_upper()
				for ai2 in game.ais:
					if ai2.team == t:
						lv[t] += ", " + String(AI.STRATEGIES[ai2.plan_key()]["name"]).to_upper()
		game.mlog.begin(lv)
		if game.sandbox:
			game.mlog.add("(sandbox match)")
	if cfg.has("net"):
		cfg["net"]["lobby"].begin(game, last_cfg)      # online: tell the guests, open the session
	var c := Controls.new()
	c.game = game
	game.controls = c
	game.add_child(c)
	var hud := preload("res://scripts/ui/hud.gd").new()
	hud.game = game
	hud.controls = c
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	c.hud = hud
	game.hud = hud
	ui_layer.add_child(hud)
	hud.settings_requested.connect(func() -> void: open_match_settings())
	hud.music_requested.connect(func() -> void: open_match_music())
	hud.settings_back.connect(func() -> void:
		if _match_music and _match_music_from == "settings":
			show_settings("SOUND")          # (Esc on the music player opened from Settings: back to Settings > SOUND)
		elif _match_settings:
			close_match_settings())
	hud.quit_requested.connect(func() -> void:
		if watching:
			_to_replays()
		else:
			_quit_match())
	hud.save_requested.connect(func() -> void: mission_save_now())
	hud.load_requested.connect(func() -> void: mission_load("save"))
	if game.demo:
		# computers only: the VIEW dropdown (all vision, a player's vision, follow a player)
		var sp := Spectator.new()
		sp.game = game
		game.spectator = sp
		game.add_child(sp)
		# the AI STORY: what each computer plans and why, told on its panel and by the narrator (0.27.0)
		# (an online spectator has none: the computers think on the host; docs/online_spectators.md)
		var st := AIStory.new() if not game.net_watch else null
		if st:
			st.name = "AIStory"
			st.game = game
			game.ai_story = st
			game.add_child(st)
	if game.mission:
		var mui := MissionUi.new()        # the mission's dialogue box and objectives (scripts/campaign/mission_ui.gd)
		mui.game = game
		mui.run = game.mission
		ui_layer.add_child(mui)
		if game.mission.watch_start:
			CampaignAutopilot.set_mine(game, true)      # (WATCH: the computer plays your side from the start: campaign-watch)
		if not game.puppet:
			for t in slots.size():
				if String(slots[t]["who"]) == "pilot":      # (a campaign room's computer seat on the other side: its pilot)
					var ap := CampaignAutopilot.of(game, game.mission.side_of_team(t))
					if ap and not ap.on:
						ap.set_on(true)
	if game.sandbox:
		var sbx := SandboxPanel.new()
		sbx.game = game
		ui_layer.add_child(sbx)
	if not watching:
		game.ended.connect(_on_end)
	if cfg.get("lab", false):
		CwLab.setup(game)
	var foes: Array = []
	for t in game.n_players():
		if game.hostile(t, game.human):
			foes.append(game.faction_of(t))
	Music.me.match_started(game.faction_of(game.human), foes,
			String(game.mission.data.get("music", "")) if game.mission else "")
	var amb: String = game.mapgen.biome_a if game.mapgen else ""
	Music.me.ambience(String(MapGen.BIOMES.get(amb, {}).get("amb", amb)))
	if cfg.has("resume"):
		SaveGame.restore(game, cfg["resume"])
		last_cfg.erase("resume")
	_save_t = 0.0
	_save_job = null           # (a save of the last match still being written: dropped)
	if not game.demo:
		hud.start_countdown(3.0)
		hud.count_hold = cfg.has("net")      # online: held until every player has loaded (NetSession "ready"/"go")
	if watching:
		last_cfg = kept_cfg
		var rp: ReplayPlayer = ReplayMix.play_mixed(game, _replay_data) if mixed else ReplayPlayer.play(game, _replay_data)
		_replay_data = {}
		var bar := ReplayBar.new()
		bar.game = game
		bar.player = rp
		bar.process_mode = Node.PROCESS_MODE_ALWAYS
		ui_layer.add_child(bar)
		bar.quit.connect(func() -> void: _to_replays())
		if rp.view_only and rp.me >= 0 and game.spectator:
			game.spectator.set_mode("free", rp.me, true)      # (your view only: under your fog to begin with)
		elif game.spectator:
			game.spectator.set_mode("all", 0, true)
	elif not game.edit_mode:
		# every match is recorded (docs/replays.md): the skirmish, the online host (every side), an online guest (what it
		# was sent: its own view, kept until the host's whole replay comes)
		# Settings REPLAY RECORDING: FULL, LIGHT (fewer pictures) or OFF (none; online the host still records, at LIGHT)
		var online_host := game.net != null and game.net.is_host
		if Settings.replay_mode() == "mixed" and not game.puppet:
			ReplayMixRecorder.start_mixed(game, last_cfg, human)      # (MIXED: the commands and a keyframe every 10 s: docs/replay_mixed.md)
		else:
			# (an online spectator is sent every side: its record is whole, not one side's view; the host's whole replay
			# still replaces it at the end, as a player's: docs/online_spectators.md)
			ReplayRecorder.start(game, last_cfg, human, game.puppet, ReplayRecorder.rate_for(Settings.replay_mode(), online_host), game.net_watch)
	if not tour_game.is_empty() and not watching:
		TournamentPage.watch_game(self)       # (a tournament's game: its time limit, the quick mode: docs/tournament.md)
	if not watching:
		# ACHIEVEMENTS (scripts/achievements.gd): who plays, and the match's counts (none in a demo, replay, sandbox...)
		var akind := "mission" if game.mission else ("ww" if ww_battle != null else ("online" if cfg.has("net") else "skirmish"))
		Achievements.match_started(game, cfg, slots, akind)


## QUIT from the match menu: a campaign mission goes back to its storyline's hub (where its card offers CONTINUE), any
## other match to the main menu (player-comforts).
func _quit_match() -> void:
	if not tour_game.is_empty():
		var tid := String(tour_game.get("tid", ""))
		tour_game = {}
		_tour_back(tid, "The game was left before its end: no result was recorded.")
		return
	if ww_battle != null:
		_ww_back(ww_battle.leave())       # (a world war's battle left: lost for the player's side, back to the war)
		return
	var mid := ""
	if game and game.mission and not bool(game.mission.data.get("tutorial", false)) and game.net == null:
		mid = game.mission.id
	_to_menu()
	if mid != "":
		CampaignMenu.back_to_hub(self, mid)


## The match menu's SAVE in a campaign mission: written now, said in a toast.
func mission_save_now() -> void:
	if game and MissionSave.write(game, last_cfg, "save"):
		_autosave()      # (where you left it too, so CONTINUE and SAVE agree now)
		if game.hud:
			game.hud.toast("Saved.", false)
	elif game and game.hud:
		game.hud.toast("This can't be saved.", false)


## A CHECKPOINT (MissionRun.checkpoint_wanted: a new part of the mission, a primary objective met).
func mission_checkpoint() -> void:
	if game and Campaign.ironman():
		_autosave()      # (IRONMAN: no checkpoint; where you left it is written at once instead, a choice made sticks)
		return
	if game and MissionSave.write(game, last_cfg, "checkpoint"):
		_autosave()
		if game.hud:
			game.hud.toast("Checkpoint.", false)


## Load a mission's save of that kind ("save", "checkpoint", "auto") and play on from it.
func mission_load(kind: String, mid := "") -> void:
	if mid == "" and game and game.mission:
		mid = game.mission.id
	var d := MissionSave.peek(mid, kind)
	if d.is_empty():
		if game and game.hud:
			game.hud.toast("Nothing saved to load.", false)
		return
	get_tree().paused = false
	Engine.time_scale = 1.0
	if game and game.rec and not game.rec.done:
		game.rec.finish(-1, true)      # (the replay so far is kept, as when leaving)
	if game:
		game.queue_free()
		game = null
	Game._tex_cache.clear()
	start(MissionSave.resume_cfg(d))


func _to_menu() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	if ranked_match != "" and game and game.net and not game.net.is_host and not game.over and game.net.link and game.net.link.is_open():
		# RANKED: leaving on purpose is giving up now (the match server would otherwise wait a minute for a dropped
		# connection, the opponent paused: docs/ranked_ladder.md)
		game.player_surrender()
		game.net.link.flush()
		ranked_match = ""
	if game and game.rec and not game.rec.done:
		var rp_left := game.rec.finish(-1, true)      # (left before the end: the replay so far is kept)
		if game.net and game.net.is_host and rp_left != "":
			game.net.send_replay(rp_left, true)       # (the host leaves: the match is over for the friends too, who get it at once)
		elif game.net and not game.net.is_host and game.net.rp_path != "" and rp_left != "":
			ReplayFile.delete(rp_left)                 # (the host's whole replay came: this view is not needed)
	if game and game.replay:
		game.queue_free()
		game = null
	if game:
		_autosave()      # (leaving a match keeps it as it is now: CONTINUE brings back the groups and camera hotkeys too)
		# a watched or online match left before its end still keeps its log (MATCH LOGS); a skirmish keeps its
		# running log as "unfinished" (the autosave above) and can be continued
		if (game.demo or game.net) and not game.over and game.mlog:
			game.mlog.add("(stopped watching before the end)" if game.demo else "(left the match before the end)")
			game._sample_stats()
			game.mlog.finish(-1)
			_save_log(game.mlog.text())
		game.queue_free()
		game = null
	if net_lobby:
		net_lobby.dispose()
		net_lobby = null
	# (qa-perf, 0.33.8: the match's unit and building pictures are let go at the menu: Game.tex kept every strip ever shown
	# for the whole session, 100 to 260 MB of graphics memory per matchup, all of them after a few different matches;
	# the next match loads its own again while it starts (ArtWarm))
	Game._tex_cache.clear()
	show_menu()


func _on_end(winner: int) -> void:
	if game == null:
		return  # (the match already let go, e.g. a test that ends a mission after tearing its game down)
	Achievements.match_end(game, winner)      # (a campaign mission's are judged at its end: CampaignMenu.mission_end)
	var won := game.demo or (winner >= 0 and game.allied(winner, game.human))
	Music.me.match_ended(won, game.faction_of(maxi(winner, 0) if game.demo else game.human))
	if not game.demo:
		Sfx.announce(game.faction_of(game.human), "victory" if won else "defeat", 1.0)
	game._sample_stats()
	if game.mlog:
		game.mlog.finish(winner)
		_save_log(game.mlog.text())
	if game.mission and game.mission.watch_start:
		pass      # (WATCH: your own run's saves are left alone: campaign-watch)
	elif game.mission:
		# (a campaign mission over: where you left it is gone; a defeat keeps its CHECKPOINT for RETRY FROM CHECKPOINT,
		# a victory clears it; a skirmish's autosave is not touched: player-comforts)
		var mid := game.mission.id
		MissionSave.clear(mid, "auto")
		if won and game.mission.mode == "solo":
			MissionSave.clear(mid, "checkpoint")
	else:
		SaveGame.clear()
	var rp_path := ""
	if game.rec:
		rp_path = game.rec.finish(winner)
		if game.net and game.net.is_host and rp_path != "":
			game.net.send_replay(rp_path)          # (each guest gets the whole replay: docs/replays.md)
		elif game.net and not game.net.is_host and game.net.rp_path != "" and rp_path != "":
			ReplayFile.delete(rp_path)              # (the host's whole replay came first)
			rp_path = game.net.rp_path
	elif game.net and not game.net.is_host and game.net.rp_path != "":
		rp_path = game.net.rp_path                  # (REPLAY RECORDING OFF: no view of its own, the host's whole replay came)
	last_replay = rp_path            # (a dedicated match host keeps it as the match's evidence: tools/server/match_server.gd)
	await get_tree().create_timer(1.2, true, false, true).timeout
	if game == null:
		return
	if game.mission and bool(game.mission.data.get("tutorial", false)):
		TutorialMenu.lesson_end(self, game, winner, rp_path)       # (a lesson: its tick, NEXT LESSON, the list)
		return
	if game.mission:
		CampaignMenu.mission_end(self, game, winner, rp_path)      # (won / lost, the story's branch, then the report if wanted)
		return
	if ww_battle != null:
		_ww_back(ww_battle.finish(game, winner))      # (a world war's battle: its survivors back onto the world map)
		return
	if not tour_game.is_empty():
		TournamentPage.game_over(self, game, winner, rp_path)      # (a tournament's game: its result into the bracket)
		return
	show_battle_report(winner, rp_path)


## TOURNAMENTS (scripts/tournament/, docs/tournament.md): the game of a tournament now being played ({} none:
## "tid", "mid", "gi", "kind" computer / online / spectate, ...) and the organiser's desk (TournamentNet, kept here so
## it stays open while the organiser plays or watches).
var tour_game := {}
var tour_desk: Node = null


## Back to the tournament after one of its games (or leaving it).
func _tour_back(tid: String, note := "") -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	if game and game.rec and not game.rec.done:
		game.rec.finish(-1, true)
	if game and game.mlog:
		# (a tournament's game keeps its match log like any other: one left before its end is closed and kept here
		# (one that ended was kept by _on_end); the tournament page offers COPY LAST GAME'S LOG)
		if not game.over:
			game.mlog.add("(left the tournament game before its end)")
			game._sample_stats()
			game.mlog.finish(-1)
			_save_log(game.mlog.text())
		TournamentPage.last_log = game.mlog.text()
	if game:
		game.queue_free()
		game = null
	if net_lobby:
		net_lobby.dispose()
		net_lobby = null
	SaveGame.clear()
	Game._tex_cache.clear()
	TournamentPage.show_tournament(self, tid, note)


## PLAY EVERY GAME QUICKLY: the next game of an ALL COMPUTER tournament, straight after the last.
func _tour_next_quick(tid: String) -> void:
	_tour_back(tid)
	var p := ui_layer.find_child("TournamentPage", true, false)
	if p and p.t and not p.t.done():
		p._computer_next(true, true)


## THE WORLD WAR (scripts/worldwar/): a battle fought on the field is over (or left): back to the war's map with
## the result. No skirmish save is kept for it.
var ww_battle: WWBattle = null
## THE WORLD WAR ONLINE (scripts/worldwar/ww_net.gd, docs/ww_online.md): the war's room, kept here so it stays open
## while one of its battles is played.
var ww_net: WWNet = null


func _ww_back(res: Dictionary) -> void:
	var b := ww_battle
	ww_battle = null
	get_tree().paused = false
	Engine.time_scale = 1.0
	if game and game.rec and not game.rec.done:
		game.rec.finish(-1, true)
	if game:
		game.queue_free()
		game = null
	if net_lobby:
		net_lobby.dispose()          # (an online battle's match room: docs/ww_online.md)
		net_lobby = null
	SaveGame.clear()
	Game._tex_cache.clear()
	var w := b.war
	if ww_net and is_instance_valid(ww_net) and ww_net.war:
		w = ww_net.war              # (online: the host's war, or a guest's newest copy of it)
	WWPage.show_war(self, w, String(res.get("text", "")))


## The battle report over the finished match (a campaign mission's end screen opens it on request).
func show_battle_report(winner: int, rp_path: String) -> void:
	var o := preload("res://scripts/ui/battle_report.gd").new()
	o.game = game
	o.winner = winner
	o.theme = _theme()
	o.process_mode = Node.PROCESS_MODE_ALWAYS
	o.play_again.connect(func() -> void:
		if net_lobby:
			_to_menu()          # (an online match is not played again from here: the room is closed)
		else:
			start())
	o.to_menu.connect(func() -> void: _to_menu())
	o.view_map.connect(func() -> void: _view_map(o))
	o.replay_path = rp_path
	o.watch_replay.connect(func(path: String) -> void:
		_to_menu()
		start_replay(path))
	if ranked_match != "":
		# (the ladder's result and the rating change, under the headline: on its own over the screen's top it covered
		# the report's VICTORY / DEFEAT, playtest 2026-11-21)
		o.extra = RankedMenu.result_panel(self, ranked_match)
		ranked_match = ""
	ui_layer.add_child(o)


## VIEW MAP on the battle report: the report steps aside, the whole map is shown (no fog) and
## the camera can roam to see what the enemy did; a small bar brings the report back.
func _view_map(report: Control) -> void:
	if game == null:
		return
	game.reveal = true
	game.map_view = true
	game.refresh_fog()
	report.visible = false
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 70)
	bar.process_mode = Node.PROCESS_MODE_ALWAYS
	for bt in [["BATTLE REPORT", "report"], ["MENU", "menu"]]:
		var b := Button.new()
		b.text = bt[0]
		b.custom_minimum_size = Vector2(190, 52)
		b.pressed.connect(func() -> void:
			Sfx.play_any(["ui/click", "click"])
			if bt[1] == "menu":
				_to_menu()
			else:
				game.map_view = false
				report.visible = true
				bar.queue_free())
		bar.add_child(b)
	ui_layer.add_child(bar)


## RANDOM / FITS MAP colours become real palette colours, all different.
func _resolve_colours(cfg: Dictionary) -> void:
	var slots: Array = cfg["slots"]
	var used := {}
	for sl in slots:
		if int(sl["colour"]) >= 0:
			used[int(sl["colour"])] = true
	var avoid: Array = []
	var mid: String = String(cfg.get("map", ""))
	if MapGen.MAPS.has(mid) or MapData.NAMED.has(mid):
		for biome in MapGen.biome_of(mid).split("+"):
			avoid += Defs.BIOME_AVOID.get(biome, [])
	# THE FACTION'S OWN COLOUR FIRST (icons-team-colour, docs/qa_ui_review.md proposal 15): a slot left on its default
	# ("Fits map") with a faction picked takes that faction's colour (Crown purple, Clockwork red, Brood green) while
	# nobody has it; a mirror's second player, or a colour already taken, falls to the old pick below.
	for sl in slots:
		var f := String(sl.get("faction", "random"))
		if int(sl["colour"]) != Defs.COLOUR_FITS_MAP or f == "random" or not Defs.FACTIONS.has(Defs.base_faction(f)):
			continue
		var own: int = TeamIcon.FACTION_SLOT.get(Defs.base_faction(f), -1)
		if own >= 0 and not used.has(own):
			sl["colour"] = own
			used[own] = true
	for sl in slots:
		var c := int(sl["colour"])
		if c >= 0:
			continue
		var free: Array = range(Defs.PALETTE.size()).filter(func(k: int) -> bool: return not used.has(k))
		if c == Defs.COLOUR_FITS_MAP:
			var fit: Array = free.filter(func(k: int) -> bool: return not avoid.has(Defs.PALETTE[k][0]))
			if not fit.is_empty():
				free = fit
		var pick: int = free[randi() % free.size()] if not free.is_empty() else 0
		sl["colour"] = pick
		used[pick] = true


## Every match log is also kept in user://logs (the last 20).
func _save_log(t: String) -> void:
	var name := "user://logs/match_%s.txt" % Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_")
	_write_log(name, t)
	SaveGame.wait()
	if FileAccess.file_exists("user://logs/unfinished.txt"):
		DirAccess.remove_absolute("user://logs/unfinished.txt")


func _write_log(path: String, t: String) -> void:
	if OS.get_thread_caller_id() == OS.get_main_thread_id():
		SaveGame.wait()           # (an autosave's log still being written on its thread: SaveGame.write_async)
	DirAccess.make_dir_recursive_absolute("user://logs")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(t)
		f.close()
	var files := Array(DirAccess.get_files_at("user://logs")).filter(func(f: String) -> bool: return f.begins_with("match_"))
	files.sort()
	while files.size() > 20:
		DirAccess.remove_absolute("user://logs/" + String(files.pop_front()))


## Web: go full screen on the first click or tap (browsers only allow it then), and on a
## computer ask the browser to give Esc to the game: Chrome and Edge then leave full screen
## only when Esc is HELD, so a quick Esc just closes a card. Settings > FULL SCREEN turns it off.
## (Phones only: on a computer the browser's own full screen (F11) is used, which Esc never
## leaves; the game's kind is left by Esc in some browsers, Brave among them.)
func _web_fullscreen() -> void:
	if _went_fullscreen or not OS.has_feature("web") or not Settings.fullscreen or Settings.pc():
		return
	_went_fullscreen = true
	JavaScriptBridge.eval("""
		(function(){
			var el = document.documentElement;
			if (document.fullscreenElement) return;
			var req = el.requestFullscreen || el.webkitRequestFullscreen;
			if (!req) return;
			var p = req.call(el, {navigationUI: 'hide'});
			if (p && p.then) p.then(function(){
				if (navigator.keyboard && navigator.keyboard.lock) navigator.keyboard.lock(['Escape']).catch(function(){});
				if (screen.orientation && screen.orientation.lock) screen.orientation.lock('landscape').catch(function(){});
			}).catch(function(){});
		})();
	""", true)


func _web_leave_fullscreen() -> void:
	if not OS.has_feature("web"):
		return
	_went_fullscreen = false
	JavaScriptBridge.eval("""
		(function(){
			if (navigator.keyboard && navigator.keyboard.unlock) navigator.keyboard.unlock();
			if (document.fullscreenElement && document.exitFullscreen) document.exitFullscreen();
		})();
	""", true)


func _input(event: InputEvent) -> void:
	if event.is_pressed() and not event.is_echo():
		if event is InputEventKey or event is InputEventJoypadButton or event is InputEventAction:
			_last_kbd = true
		elif event is InputEventMouseButton or event is InputEventScreenTouch:
			_last_kbd = false
	# the desktop program: F11 or Alt+Enter switches full screen (in a browser F11 is the browser's own)
	if event is InputEventKey and event.pressed and not event.echo and not OS.has_feature("web") and Settings.can_window_full():
		var ke := event as InputEventKey
		if ke.keycode == KEY_F11 or (ke.alt_pressed and ke.keycode in [KEY_ENTER, KEY_KP_ENTER]):
			get_viewport().set_input_as_handled()
			toggle_window_full()
			if is_instance_valid(_settings_root) and _settings_root.is_inside_tree() and settings_tab == "DISPLAY":
				show_settings()
			return
	# APM: every click, tap and key press while you play (not while paused, watching or over)
	if game and not game.over and not game.demo and not game.edit_mode and not get_tree().paused:
		if (event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]) \
				or (event is InputEventKey and event.pressed and not event.echo) \
				or (event is InputEventScreenTouch and event.pressed):
			game.note_action()
	# a click or tap while not in full screen (the first one, or after leaving it): full screen
	# again, the kind where the game keeps Esc (if the setting is on)
	if _went_fullscreen and OS.has_feature("web") and Settings.fullscreen and not Settings.pc() \
			and ((event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed)) \
			and not bool(JavaScriptBridge.eval("!!(document.fullscreenElement || window.innerHeight >= screen.height - 2)", true)):
		_went_fullscreen = false
	if not _went_fullscreen and OS.has_feature("web") and Settings.fullscreen and not Settings.pc() \
			and ((event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed)):
		_web_fullscreen()
