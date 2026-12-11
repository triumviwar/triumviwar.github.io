class_name Rebels
extends RefCounted
## THE FREE ASSEMBLY (campaign mission 1, docs/campaign_m1_build.md): a minor, non-playable side, GREEN AND BLACK.
## Until the owner's own rebel art arrives, its men are STAND-INS: Crown units in the rebels' team colour, given a ROLE
## here. Everything the rebels are is in this one table, so the real sprites can replace the stand-ins without touching
## the mission:
##   - a mission's "units" entry or "spawn" action says "as": "<role>" (and its "kind" is the role's own kind);
##   - MissionRun.apply_role puts the role on the unit: its sprites (ART, if the folder is in), its name over the bar,
##     its torch.
## To drop in the owner's sprites for a role: put the strips in assets/units/<art>/ (<anim>_<dir>.png, the same
## animation names as the stand-in's kind: a militiaman needs a Musketeer's idle/walk/aim/fire/reload/melee/death),
## and add the art's cell, anchor and frame counts to RebelArt.ART (scripts/campaign/rebel_art.gd). The role then
## wears them; nothing else changes.

## role -> {kind: the Defs unit it plays as, art: its own sprites (used once listed in ART), name: shown over its bar,
## torch: burns enemy buildings it stands at}
const ROLES := {
	"militia": {"kind": "musketeer", "art": "rebel_militia", "about": "Free Assembly militia: a musket and a green cockade."},
	"torch": {"kind": "labourer", "art": "rebel_torch", "torch": true, "about": "A torch-bearer: sets barns and houses alight."},
	"pikeman": {"kind": "pikeman", "art": "rebel_pikeman", "about": "A pike from the farm armouries."},
	"varenne": {"kind": "dismounted", "art": "rebel_varenne", "name": "Etienne Varenne", "about": "The Free Assembly's orator."},
	# CAMPAIGN PEOPLE beyond the rebels (the Clockwork prologue, docs/campaign_c01_build.md): this table is the campaign's
	# roles in general now. People are stand-ins until drawn (their "art" folder named here, used once it is in).
	"citizen": {"kind": "labourer", "art": "c_citizen", "about": "A townsman of Nuremberg."},
	"hollweg": {"kind": "missionary", "art": "c_hollweg", "name": "Meister Hollweg", "hp": 260, "about": "Master of the Guild of the Escapement."},
	"jakob": {"kind": "labourer", "art": "c_jakob", "name": "Jakob", "hp": 180, "about": "Hollweg's journeyman."},
	"ferrer": {"kind": "missionary", "art": "c_ferrer", "name": "Father Ferrer", "about": "A Jesuit astronomer and engineer."},
	# ACT 1's a04_visit (docs/campaign_a04_build.md): Ferrer on his inspection (harder to kill: the mission's hero) and his
	# lay brothers (Missionaries: they bring the fallen back)
	"ferrer_visit": {"kind": "missionary", "art": "c_ferrer", "name": "Father Ferrer", "hp": 300, "about": "A Jesuit astronomer and engineer, the Roman College's inspector."},
	"lay_brother": {"kind": "missionary", "art": "c_lay_brother", "about": "A lay brother of the Society, travelling with Father Ferrer."},
	# THE BROOD PROLOGUE (docs/campaign_b01_build.md): the station's people, the garrison's, and LINNEA, a Brood Mother's
	# kind drawn at a third of her size ("scale") until her own art exists
	"lindqvist": {"kind": "musketeer", "art": "b_lindqvist", "name": "Dr. Lindqvist", "hp": 320, "about": "The Academy's naturalist, with a fowling piece."},
	"valadares": {"kind": "dismounted", "art": "b_valadares", "name": "Valadares", "hp": 320, "about": "The Crown's mapmaker: pistol and machete."},
	"pieter": {"kind": "labourer", "art": "b_pieter", "name": "Pieter", "hp": 110, "about": "Lindqvist's young preparator."},
	"teles": {"kind": "dismounted", "art": "b_teles", "name": "Lieutenant Teles", "hp": 160, "about": "Commands the fort at São Gabriel."},
	"joaquim": {"kind": "missionary", "art": "b_joaquim", "name": "Frei Joaquim", "about": "The Carmelite of the mission village."},
	"villager": {"kind": "labourer", "art": "b_villager", "about": "A villager of Nossa Senhora de Nazaré."},
	"benedito": {"kind": "labourer", "art": "b_benedito", "name": "Benedito", "hp": 120, "about": "The river trader with the canoes."},
	"linnea": {"kind": "brood_mother", "art": "b_linnea", "name": "Linnea", "hp": 900, "scale": 0.3, "about": "Specimen One."},
	# (a03_plateau, three months on: she has grown, drawn at half the Mother's size among her own)
	"linnea_grown": {"kind": "brood_mother", "art": "b_linnea", "name": "Linnea", "hp": 1400, "scale": 0.5, "about": "Specimen One, grown."},
	# (a03_plateau: a man of Nazaré who knows the paths up the cloud mountain)
	"guide": {"kind": "labourer", "art": "b_villager", "name": "Guide", "hp": 90, "about": "A man of Nazaré who knows the mountain's paths."},
	# (a03b_smugglers: the river smuggler Valadares hires; the river trader's art stands in)
	"mendonca": {"kind": "labourer", "art": "b_benedito", "name": "Mendonça", "hp": 120, "about": "A river smuggler who knows the back of the cloud mountain."},
	# Act 1's a01_presses (Lyon, spring 2768): the young priest, the garrison's captain, the Assembly's runners and its
	# master printer, the silk-weavers of the Croix-Rousse (stand-ins until drawn)
	"tomasz": {"kind": "missionary", "art": "a_tomasz", "name": "Father Tomasz", "hp": 360, "about": "A young priest of a Lyon parish, ordained this spring."},
	"delorme": {"kind": "dismounted", "art": "a_delorme", "name": "Captain Delorme", "hp": 220, "about": "Captain of the Crown's garrison at Lyon."},
	"runner": {"kind": "labourer", "art": "a_runner", "about": "A runner of the Free Assembly with a bundle of pamphlets."},
	"printer": {"kind": "labourer", "art": "a_printer", "name": "Master Rouvière", "hp": 300, "about": "The master printer of the great press under the hill."},
	"weaver": {"kind": "labourer", "art": "c_citizen", "about": "A silk-weaver of the Croix-Rousse."},
	# Act 1's a06_barricades (Paris, July 2769): the field marshal, the captain of the guns, the Virginia volunteers, the
	# Lyon men at the barricades, Varenne in his hall (harder to kill than in Virginia: he is to be taken alive)
	"fairleigh": {"kind": "dismounted", "art": "a_fairleigh", "name": "Field Marshal Fairleigh", "hp": 320, "about": "Lord Edmund Fairleigh, once Governor of Virginia, now the King's field marshal."},
	"ruggieri": {"kind": "dismounted", "art": "a_ruggieri", "name": "Colonel Ruggieri", "hp": 220, "about": "Matteo Ruggieri, the guns' colonel since Virginia."},
	"volunteer": {"kind": "musketeer", "art": "a_volunteer", "about": "A Virginia volunteer: one of the families saved at the Hollins farm."},
	"lyon_man": {"kind": "musketeer", "art": "rebel_militia", "about": "A Lyon weaver come to the barricades of Paris."},
	"varenne_hall": {"kind": "dismounted", "art": "rebel_varenne", "name": "Etienne Varenne", "hp": 260, "about": "The Free Assembly's orator, in his hall."},
	# the a06 slot's other branch, a06b_pulpits (docs/campaign_a06b_pulpits_build.md)
	"parisian": {"kind": "labourer", "art": "c_citizen", "about": "A Parisian of the poor quarters, a catechism in his pocket."},
	"square_agitator": {"kind": "musketeer", "art": "rebel_militia", "about": "An agitator of the Free Assembly on a square: a musket and a bundle of pamphlets."},
	# Act 1's a05_specimens (the plateau's foot, the dry season 2769): the Academy's porters and hired guns, its CAGE CARTS
	# (a Powder Wagon with a cage on it: "cart" never blows up, MissionRun.cart_bind), the young Sire it cages (a Tyrant
	# Sire drawn small), Benedito with the canoes
	"porter": {"kind": "labourer", "art": "b_villager", "about": "A porter hired at the Barra for the Academy's expedition."},
	"hired_gun": {"kind": "musketeer", "art": "b_hired_gun", "about": "A musketeer hired at the Barra to guard the cages."},
	"cage_cart": {"kind": "powder_wagon", "art": "b_cage_cart", "name": "Cage cart", "hp": 320, "cart": true, "about": "An ox cart with a cage of iron bars: a creature in it, the expedition's powder under it."},
	# act2-engine0: CARGO CARTS (d02's families, d01's gold): a cart that never blows up, at the column's walking pace
	# ("speed": a Musketeer walks 62) so an escort never waits for it
	"family_cart": {"kind": "powder_wagon", "name": "Family cart", "hp": 300, "cart": true, "speed": 58, "about": "A covered cart with a family and its things aboard. Keep it safe to the end of the road."},
	"gold_cart": {"kind": "powder_wagon", "name": "Gold cart", "hp": 360, "cart": true, "speed": 58, "about": "An iron-bound cart with the mine's gold. Bring it to the coast."},
	# Act 2's d02_exodus (Fürth to the Main, February 2771): the guild's two other carts, the Crown's commissary and the
	# colonel of its Franconian army (stand-ins until drawn)
	"spring_cart": {"kind": "powder_wagon", "art": "d_spring_cart", "name": "The spring cart", "hp": 420, "cart": true, "speed": 58, "about": "Hollweg's travelling spring on a cart: every machine of the guild on the brass plates round it is wound."},
	"drawings_cart": {"kind": "powder_wagon", "art": "d_drawings_cart", "name": "The drawings cart", "hp": 300, "cart": true, "speed": 58, "about": "Iron-bound chests: Hollweg's drawings of the Perpetual, every sheet."},
	"brandt": {"kind": "dismounted", "art": "d_brandt", "name": "Commissary Brandt", "hp": 220, "about": "The Crown's commissary from the chancery, with Rome's verdict in his satchel."},
	"rauch": {"kind": "cuirassier", "art": "d_rauch", "name": "Colonel von Rauch", "hp": 260, "about": "Colonel of the Crown's Franconian army, who held the Fürth line beside the guild."},
	"young_sire": {"kind": "tyrannosaur", "art": "b_young_sire", "name": "The young Sire", "hp": 480, "scale": 0.55, "about": "A young Tyrant Sire, two years old, asleep in the ferns."},
	# Act 1's a07_council (Rome, Lent 2770): the young King himself in the field (the mission's hero), the Swiss at Saint
	# Peter's, the captain of Rome's garrison, the Romans of the quarters and the mob that turns on the machines
	"king_young": {"kind": "dismounted", "art": "a_king_young", "name": "The King", "hp": 380, "about": "The young King, three years crowned, in his own city."},
	"swiss": {"kind": "pikeman", "art": "a_swiss", "about": "A Swiss Guard of Saint Peter's: halberd and striped doublet."},
	"captain_rome": {"kind": "dismounted", "art": "a_delorme", "name": "Captain of the Garrison", "hp": 220, "about": "Captain of Rome's garrison on the east bank."},
	"roman": {"kind": "labourer", "art": "c_citizen", "about": "A Roman of the quarters on the east bank."},
	"roman_mob": {"kind": "pikeman", "art": "c_citizen", "about": "A Roman with a pike and a grudge against clever machines."},
	# Act 2's d03_fazenda (the island below Óbidos, the dry season 2772): Lindqvist's breeding Mother (a Brood Mother's
	# kind drawn small, as Linnea in b01), his keepers with the lures, the Assembly men he hired after Paris (a06 `varenne`
	# executed), the commission's magistrate (stand-ins until drawn)
	"young_mother": {"kind": "brood_mother", "art": "b_linnea", "name": "The young Mother", "hp": 1000, "scale": 0.42, "about": "A young Brood Mother of Lindqvist's stock, not yet grown: his breeding animal."},
	"keeper": {"kind": "musketeer", "art": "b_hired_gun", "name": "Keeper", "hp": 140, "about": "One of Lindqvist's keepers, a musket on his back and a brass lure on a chain."},
	"assembly_keeper": {"kind": "musketeer", "art": "rebel_militia", "name": "Assembly guard", "about": "A Free Assembly man hired to guard the fazenda after Paris: he asks no questions."},
	# Act 2's d06_queen (the island in the wet season 2775): three Brood Mothers, animals all (THE BROOD IS NOT A PERSON:
	# no names): the player's, grown three years; the second one Lindqvist bred; a wild one off the flood (stand-ins: the
	# Brood Mother's art drawn small, as in b01 / d03)
	"grown_mother": {"kind": "brood_mother", "art": "b_linnea", "name": "The Mother", "hp": 2000, "scale": 0.5, "about": "A Brood Mother of Lindqvist's stock, three years grown, rooted in the big pen."},
	"pen_mother": {"kind": "brood_mother", "art": "b_linnea", "name": "The east pen's Mother", "hp": 800, "scale": 0.44, "about": "Another of Lindqvist's breeding Mothers, younger, fenced in the north-east pen."},
	"wild_mother": {"kind": "brood_mother", "art": "b_linnea", "name": "The wild Mother", "hp": 1000, "scale": 0.48, "about": "A wild Brood Mother carried onto the island by the flood."},
	# Act 2's d08_rivers (the Rio Negro in the floods, 2778): the swarm's forward Mothers rooting down the far bank
	# (animals, no names: "a forward Mother" is what Valadares' men called them), the Barra's garrison
	"bank_mother": {"kind": "brood_mother", "art": "b_linnea", "name": "A forward Mother", "hp": 600, "scale": 0.46, "about": "A Brood Mother of the swarm, walking down the far bank to root on it."},
	"barra_sergeant": {"kind": "musketeer", "name": "The Barra's sergeant", "hp": 160, "about": "The sergeant of the Barra's garrison, twenty years on the Rio Negro."},
	"fonseca": {"kind": "dismounted", "art": "a_delorme", "name": "Desembargador Fonseca", "hp": 220, "about": "The commission's magistrate, a judge of the Relação, with Rome's order."},
	# Act 2's d04_concordia (the southern highlands, 2773): the guild's settlers, the council's secular voice (Varenne by
	# a06 `varenne` spared, Citizen Morel by executed: they speak, they don't fight), the valley's militia, ranchers and
	# people, its priest, the crates' soldiers (stand-ins until drawn)
	"settler": {"kind": "labourer", "art": "c_citizen", "about": "A settler of the guild: one of the families who came from Fürth."},
	"varenne_exile": {"kind": "missionary", "art": "rebel_varenne", "name": "Etienne Varenne", "hp": 260, "about": "The Free Assembly's orator, spared at Paris and sent into exile: he came to Concórdia on a ship from Lisbon."},
	"morel": {"kind": "missionary", "art": "a_runner", "name": "Citizen Morel", "hp": 240, "about": "A man of the Free Assembly who came to Concórdia after Varenne's death: he wants the valley taught."},
	"arruda": {"kind": "cuirassier", "name": "Captain Arruda", "hp": 320, "about": "Captain of the valley's militia, a cattleman of the highlands."},
	"valley_militia": {"kind": "musketeer", "about": "A militiaman of the valley: a farmer with his musket."},
	"rancher": {"kind": "cuirassier", "about": "A rancher of the valley on his working horse."},
	"colonist": {"kind": "labourer", "art": "c_citizen", "about": "A colonist of the valley: a farmer or a drover of the highlands."},
	"colonist_torch": {"kind": "labourer", "art": "c_citizen", "torch": true, "about": "A colonist of the valley with a torch and a fear of machines."},
	"anselmo": {"kind": "missionary", "art": "b_joaquim", "name": "Padre Anselmo", "hp": 240, "about": "The valley's parish priest."},
	"crate_soldier": {"kind": "clock_soldier", "name": "Pattern of 2767", "about": "A Clock Soldier from the crates of 2767, of a pattern nobody remembers building."},
	# Act 2's d01_minas (Vila Rica, Minas Gerais, 2772): Tomasz the missionary, the garrison's captain, the Free Assembly's
	# cell in the mines (its lieutenant, its men, Varenne's martyrs with a06 `varenne` executed, the miners it stirs up,
	# its agitators), the townsfolk (stand-ins until drawn)
	"tomasz_minas": {"kind": "missionary", "art": "a_tomasz", "name": "Father Tomasz", "hp": 360, "about": "A missionary in Brazil since the Council of Rome, sent to the gold country."},
	"meneses": {"kind": "cuirassier", "name": "Captain Meneses", "hp": 300, "about": "Captain Luís de Meneses, of the Governor's dragoons, commanding Vila Rica's garrison."},
	"ramos": {"kind": "dismounted", "name": "Lieutenant Ramos", "hp": 300, "about": "Lieutenant Inácio Ramos, the Free Assembly's man in the mines: an orator with a pistol."},
	"conspirator": {"kind": "musketeer", "art": "rebel_militia", "about": "A conspirator of the Free Assembly's cell, with a musket paid for in southern gold."},
	"martyr": {"kind": "musketeer", "art": "rebel_militia", "about": "One of Varenne's martyrs: he carries the dead orator's face on his sleeve."},
	"miner": {"kind": "pikeman", "art": "c_citizen", "about": "A miner of Vila Rica with a pick, angry at the tax."},
	"agitator": {"kind": "labourer", "art": "a_runner", "about": "An agitator of the Assembly with a bundle of pamphlets."},
	"townsman": {"kind": "labourer", "art": "c_citizen", "about": "A townsman of Vila Rica."},
	# Act 2's d05_aldeia (São Rafael on the Tapajós, the wet season 2776): Tomasz at his own mission, its catechist (a son of
	# the village), its militia and people, the river fort's captain, the swarm's forward Mother (an animal: no name but
	# what it is, THE BROOD IS NOT A PERSON) (stand-ins until drawn)
	"tomasz_rafael": {"kind": "missionary", "art": "a_tomasz", "name": "Father Tomasz", "hp": 360, "about": "Father Tomasz at his mission of São Rafael on the Tapajós."},
	"tiago": {"kind": "missionary", "art": "b_joaquim", "name": "Brother Tiago", "hp": 260, "about": "The catechist of São Rafael, a son of the village: he teaches in his own tongue."},
	"mission_militia": {"kind": "musketeer", "art": "b_hired_gun", "about": "A militiaman of the mission, armed by the Crown in 2773."},
	"rafael_villager": {"kind": "labourer", "art": "b_villager", "about": "A villager of São Rafael."},
	"sobral": {"kind": "cuirassier", "name": "Captain Sobral", "hp": 320, "about": "Captain Duarte Sobral, commanding the river fort on the Tapajós."},
	"forward_mother": {"kind": "brood_mother", "art": "b_linnea", "name": "The forward Mother", "hp": 1400, "scale": 0.44, "about": "A Brood Mother rooted on a mud bank in the flooded forest."},
	"captured_gun": {"kind": "cannon", "about": "The militia's field gun, taken by the conspirators from its store."},
	"mule_rider": {"kind": "cuirassier", "about": "A rider of the mule trains of the mines, gone over to the conspiracy."},
	# Act 2's d07_spring (Concórdia, 2777): Jakob's son, the honest masters' speaker (a Winder: he builds and winds); the
	# master who moves the vote; the city's people; the masters at home in the quarters (stand-ins until drawn)
	"matthias": {"kind": "winder", "art": "c_jakob", "name": "Matthias", "hp": 220, "about": "Jakob's son, a Winder of the Nuremberg quarter: the honest masters' speaker."},
	"ortlieb": {"kind": "missionary", "art": "c_citizen", "name": "Master Ortlieb", "hp": 200, "about": "A master of Concórdia's council who winds a machine every night."},
	"concordia_citizen": {"kind": "labourer", "art": "c_citizen", "about": "A citizen of Concórdia."},
	"city_master": {"kind": "missionary", "art": "c_citizen", "hp": 200, "about": "A master of one of Concórdia's quarters, at home with his machines."},
	# Act 2's d09_crossroads (the sertão, the dry season 2780; the second crossing): the army of Brazil's general and its
	# vicar general, the Virginia volunteers' sergeant (p01 `families` save), the fort's commander, the road's villagers
	# (stand-ins until drawn; new keys: Act 1's "ruggieri" and "tomasz" are the younger men)
	"ruggieri_general": {"kind": "dismounted", "art": "a_ruggieri", "name": "General Ruggieri", "hp": 420, "about": "Matteo Ruggieri, General of the army of Brazil, the guns' man since Virginia."},
	"tomasz_vicar": {"kind": "missionary", "art": "a_tomasz", "name": "Father Tomasz", "hp": 360, "about": "Father Tomasz, the frontier's vicar general, with the army of Brazil."},
	"hollins_sergeant": {"kind": "musketeer", "art": "a_volunteer", "name": "Sergeant Hollins", "hp": 200, "about": "Will Hollins of the Virginia volunteers, a sergeant now."},
	"fort_commander": {"kind": "dismounted", "name": "Major Teixeira", "hp": 320, "about": "Major Teixeira, commanding Fort Constantine on the São Francisco."},
	"sertanejo": {"kind": "labourer", "art": "b_villager", "about": "A villager of the sertão, from a village on the road."},
	# campaign-units-earlier (owner 2026-12-03: every unit by the end of Act 2): THE BAND. Tiago, the orphan of the sertão
	# who takes up the army's drum in d09; d11's band at the siege camp: Sergeant Angus Ross (Fairleigh's old piper) and the
	# fifer (Ned Hollins with p01 `families` saved, else an orphan of the burnt farm). The Drummer / Fifer / Piper's own art.
	"tiago_drummer": {"kind": "band", "name": "Tiago", "about": "Tiago, an orphan boy of the sertão: the army of Brazil gave him its drum."},
	"ross_piper": {"kind": "band_piper", "name": "Sergeant Ross", "hp": 160, "about": "Sergeant Angus Ross, Lord Fairleigh's old piper, from Virginia to the highlands of Brazil."},
	"ned_fifer": {"kind": "band_fifer", "name": "Ned Hollins", "about": "Ned Hollins, the youngest of the Hollins boys of Virginia, the army's fifer now."},
	"orphan_fifer": {"kind": "band_fifer", "name": "The fifer", "about": "An orphan of the burnt farm in Virginia, who grew up with the army and its fife."},
	# Act 2's d10_jungle (Óbidos, 2780): THE BALLOONIST (docs/campaign_worldwide_plan.md "THE BALLOONIST": Father Inácio
	# Lourenço, a Brazilian priest-aeronaut, proposed) in his own Observation Balloon; the swarm's forward Mothers rooted on
	# the river (animals with no names but what the column calls them); the old mound on Lindqvist's island; the captain of
	# Óbidos (a local man: a minor part)
	"inacio": {"kind": "balloon", "name": "Father Inácio", "hp": 360, "about": "Father Inácio Lourenço, priest and aeronaut, in his own balloon: he sees over the canopy."},
	"river_mother": {"kind": "brood_mother", "art": "b_linnea", "name": "A forward Mother", "hp": 1600, "scale": 0.46, "about": "A Brood Mother of the swarm, rooted on the river's bank: what she lays comes down the levee."},
	"old_mound": {"kind": "mound_turtle", "name": "The old mound", "hp": 1500, "about": "The swarm's oldest ground, on the ruins of Lindqvist's fazenda: a great Mound Turtle rooted there for years."},
	"obidos_captain": {"kind": "dismounted", "name": "The captain of Óbidos", "hp": 300, "about": "The captain of the fort at Óbidos, on the narrows of the Amazon."},
	# Act 2's d11_siege (Concórdia, 2780): Father Ferrer old, Rome's witness at the siege; Jakob, who hears the city's
	# ticking (no floor: he can fall); the siege train's pioneers; Hollweg with the column (d07 `spring` stopped) or on his
	# wall (running: spared, seen not met) (stand-ins until drawn; new keys: Act 1's "ferrer", "jakob", "hollweg" are younger)
	"ferrer_siege": {"kind": "missionary", "art": "c_ferrer", "name": "Father Ferrer", "hp": 320, "about": "Father Ferrer, old now, sent by Rome to the siege of Concórdia as its witness."},
	"jakob_siege": {"kind": "labourer", "art": "c_jakob", "name": "Jakob", "hp": 180, "about": "Jakob, Hollweg's old journeyman: he hears the city's ticking."},
	"pioneer": {"kind": "labourer", "about": "A pioneer of the siege train: he digs the earthworks and the mines."},
	"hollweg_prisoner": {"kind": "missionary", "art": "c_hollweg", "name": "Meister Hollweg", "hp": 260, "about": "Meister Hollweg, with the Crown's column: a prisoner who asked to come."},
	"hollweg_walls": {"kind": "missionary", "art": "c_hollweg", "name": "Meister Hollweg", "hp": 260, "about": "Meister Hollweg on the wall of his city, by the great spring."},
}

const TORCH_DPS := 6.0               # a torch-bearer's fire on a building he stands at, per second (armour ignored)
const TORCH_REACH := 26.0            # how close to a building's edge he must be
const TORCH_SEEK := 3.0              # seconds between a scripted torch-bearer's looks for the next building


static func role(r: String) -> Dictionary:
	return ROLES.get(r, {})


## A unit becomes a rebel of this role (its art if drawn, its name, its torch).
static func apply(u: Unit, r: String) -> void:
	var ro := role(r)
	if ro.is_empty() or u == null:
		return
	u.set_meta("rebel_role", r)
	var a := String(ro.get("art", ""))
	if a != "" and ArtData.UNITS.has(a):      # (RebelArt.ART lists the sprite sets that are in)
		u.art = a
		if u.sprite:
			u._set_anim(u.anim if u.anim != "" else "idle", true)
	if ro.has("name"):
		u.set_meta("mission_name", String(ro["name"]))
	if bool(ro.get("torch", false)):
		u.set_meta("torch", true)
	if bool(ro.get("cart", false)):
		u.set_meta("cage_cart", true)     # (a05: a cage cart, never blows up)
	if ro.has("scale"):
		u.set_meta("role_scale", float(ro["scale"]))      # (drawn smaller: BroodNew's Mother picture reads it)
		u.d = u.d.duplicate()                               # (its own: the sprite's scale comes from its "art_scale")
		u.d["art_scale"] = float(u.d.get("art_scale", 1.0)) * float(ro["scale"])
		if u.sprite:
			u._set_anim(u.anim if u.anim != "" else "idle", true)
		u.radius = maxf(8.0, u.radius * float(ro["scale"]))
	if ro.has("speed"):
		if not ro.has("scale"):
			u.d = u.d.duplicate()
		u.d["speed"] = float(ro["speed"])     # (act2-engine0: a cargo cart keeps the column's pace)
		u.speed = float(ro["speed"])
	if ro.has("hp"):
		u.max_hp = float(ro["hp"])     # (a hero of the story: harder to kill than the stand-in he plays)
		u.hp = u.max_hp
	u.queue_redraw()


## Every tick (MissionRun): torch-bearers burn the enemy building they stand at; the scripted ones (no person plays
## them) walk on to the nearest enemy building when they have nothing to burn.
static func tick(run: MissionRun, dt: float) -> void:
	var g := run.game
	for u in g.units:
		if u.dead or not u.has_meta("torch"):
			continue
		var best: Building = null
		var bd := INF
		for b in g.buildings:
			if b.dead or b.ghost or not g.hostile(b.team, u.team):
				continue
			if run.is_burning(b) and run.data.has("torch_fire"):
				continue          # (a07: a house already alight: on to the next)
			var dd: float = b.edge_distance(u.position)
			if dd < bd:
				bd = dd
				best = b
		if best == null:
			if u.has_meta("torch_burning"):
				u.remove_meta("torch_burning")
			continue
		if bd <= TORCH_REACH:
			u.set_meta("torch_burning", true)       # (Unit._anim_name: he plays his setting-fire strip)
			# (a07) mission "torch_fire": {"tag", "secs", "spread", "douse_side"}: a torch at a building of that tag sets it
			# ALIGHT (a spreading fire: MissionRun.set_alight), spared or not, instead of hacking at it
			var tf: Variant = run.data.get("torch_fire", {})
			if tf is Dictionary and not (tf as Dictionary).is_empty() and best.get_meta("mission_tag", "") != "" \
					and run.tagged(String(tf.get("tag", ""))).has(best):
				run.set_alight(best, tf)
				continue
			best.take_damage(TORCH_DPS * dt + maxf(float(best.armor), 0.0), u)      # (armour ignored: Entity.take_damage takes it off)
			if randf() < dt * 0.8:
				g.spawn_effect("fire", best.center() + Vector2(randf_range(-30, 30), randf_range(-20, 20)), 0.8)
			continue
		if u.has_meta("torch_burning"):
			u.remove_meta("torch_burning")
		if run.player_teams.has(u.team):
			continue
		var t := float(u.get_meta("torch_t", 0.0)) - dt
		if t <= 0.0 and (u.velocity.length() < 5.0 or u.order != "move"):
			t = TORCH_SEEK
			# (to the near edge of the building, not its middle: he must stand at it)
			var half := float(maxi(best.size.x, best.size.y)) * Defs.TILE * 0.5
			var p: Vector2 = best.center() + (u.position - best.center()).normalized() * (half * 0.75 + 4.0)
			g.group_move([u], p, false)
		u.set_meta("torch_t", t)
