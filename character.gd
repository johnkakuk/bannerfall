extends RefCounted

# Strength, agility, dexterity and intelligence. Level gains use the active job.
const PROFILES := {
	"Ashigaru": Vector4i(9, 6, 7, 5), "Archer": Vector4i(6, 7, 10, 5),
	"Herbalist": Vector4i(5, 6, 7, 10), "Monk": Vector4i(9, 8, 5, 6),
	"Scout": Vector4i(5, 10, 8, 5), "Samurai": Vector4i(10, 7, 9, 6),
	"Sniper": Vector4i(7, 7, 12, 6), "Physician": Vector4i(6, 6, 8, 12),
	"Warrior Monk": Vector4i(11, 9, 5, 7), "Shinobi": Vector4i(6, 11, 9, 6),
	"Kensei": Vector4i(11, 10, 10, 5), "Spymaster": Vector4i(6, 11, 10, 9),
	"Gunner": Vector4i(8, 7, 12, 9)
}
var title: String
var job: String
var level := 1
var experience := 0
var strength: int
var agility: int
var dexterity: int
var intelligence: int
var rng: RandomNumberGenerator

func _init(member_name: String, profession: String, random: RandomNumberGenerator) -> void:
	title = member_name
	job = profession
	reset_swords()
	equipment = KITS[job].keys()[0]
	rng = random
	var base: Vector4i = PROFILES[job]
	strength = base.x + rng.randi_range(-1, 1)
	agility = base.y + rng.randi_range(-1, 1)
	dexterity = base.z + rng.randi_range(-1, 1)
	intelligence = base.w + rng.randi_range(-1, 1)

const Goods = preload("res://accessories.gd")
var accessory := ""

func bonus_for(stat: String) -> int:
	if accessory == "" or Goods.ITEMS[accessory][1] != stat:
		return 0
	return Goods.ITEMS[accessory][2]

func max_hp() -> int:
	return 16 + strength * 4 + bonus_for("HP")

func attack(off := false) -> int:
	return strength * 2 + agility + dexterity + sword_bonus(off) + bonus_for("ATK")

func defense() -> int:
	var bonus := sword().defense_bonus if main_sword != "" else 0
	if dual():
		bonus += sword(true).defense_bonus
	return strength + agility + bonus + bonus_for("DEF")

func speed() -> int:
	return 8 + agility + bonus_for("Speed")

func accuracy() -> int:
	return 85 + dexterity * 2 + bonus_for("Accuracy")

func evasion() -> int:
	return agility * 2 + bonus_for("Evasion")

func movement() -> int:
	return 3 + mini(2, floori(agility / 10.0))

func gain_exp(amount: int) -> void:
	experience += maxi(amount, 0)
	while experience >= 100:
		experience -= 100
		level += 1
		var weights: Vector4i = PROFILES[job]
		for point in 3:
			var roll := rng.randi_range(1, weights.x + weights.y + weights.z + weights.w)
			if roll <= weights.x:
				strength += 1
			elif roll <= weights.x + weights.y:
				agility += 1
			elif roll <= weights.x + weights.y + weights.z:
				dexterity += 1
			else:
				intelligence += 1

const REQUIREMENTS := {
	"Samurai": {"Ashigaru": 2}, "Sniper": {"Archer": 2},
	"Physician": {"Herbalist": 2}, "Warrior Monk": {"Monk": 2},
	"Shinobi": {"Scout": 2}, "Kensei": {"Samurai": 1, "Warrior Monk": 1},
	"Spymaster": {"Shinobi": 1, "Sniper": 1}, "Gunner": {"Sniper": 1, "Samurai": 1}
}
const MILESTONES := {
	"Kensei": "First school", "Spymaster": "Shinobi mission", "Gunner": "Portuguese arrival"
}
# Technique name -> job that taught it, independent of its menu category.
var mastered: Dictionary = {}

func missing(target: String, events: Array) -> String:
	if target not in PROFILES:
		return "Unknown job"
	var needs := PackedStringArray()
	var rules: Dictionary = REQUIREMENTS.get(target, {})
	for source in rules:
		var count := mastered.values().count(source)
		if count < rules[source]:
			needs.append("%s %d/%d" % [source, count, rules[source]])
	if target in MILESTONES and MILESTONES[target] not in events:
		needs.append(MILESTONES[target])
	return "  •  ".join(needs)

func change_job(target: String, events: Array) -> bool:
	if not missing(target, events).is_empty():
		return false
	if job != target:
		equipment = KITS[target].keys()[0]
	job = target
	reset_swords()
	return true

# Each job supplies a choice of teaching items. Each item teaches one technique.
const KITS := {
	"Ashigaru": {"Iron sash":"Shove", "Oak crest":"Heavy blow"},
	"Archer": {"Reed charm":"Long shot", "Hawk crest":"Sure shot"},
	"Herbalist": {"Herb pouch":"Poultice", "Silk roll":"Revive"},
	"Monk": {"Prayer beads":"Palm strike", "Cotton wrap":"Mend"},
	"Scout": {"Soft boots":"Rush", "Fox mask":"Steal"},
	"Samurai": {"Crane crest":"Cleave", "Sun sash":"Resolve"},
	"Sniper": {"Falcon hood":"Far sight", "Kite crest":"Pierce"},
	"Physician": {"Remedy box":"Treatment", "White robe":"Resuscitate"},
	"Warrior Monk": {"Temple cord":"Mountain fist", "Bronze bell":"Renew"},
	"Shinobi": {"Night hood":"Twin strike", "Crow cloak":"Ambush"},
	"Kensei": {"Dawn crest":"Sunrise", "Moon sash":"Moonfall"},
	"Spymaster": {"Raven mask":"Shadow", "Black seal":"Extort"},
	"Gunner": {"Red sash":"Volley", "Brass crest":"Deadeye"}
}
const AP_COST := 100
var equipment := ""
var progress: Dictionary = {}
var secondary := ""

func equip(item: String) -> bool:
	if item not in KITS[job]:
		return false
	equipment = item
	return true

func technique() -> String:
	return KITS[job][equipment]

func select_secondary(skill: String) -> bool:
	if skill == DOUBLE or (skill != "" and skill not in mastered):
		return false
	secondary = skill
	return true

const DOUBLE := "Double Sword"
const DOUBLE_COST := 500
const SWORD_JOBS := ["Ashigaru","Samurai","Kensei","Scout","Shinobi","Spymaster"]
const Weapon = preload("res://weapon.gd")
static var SWORDS := {
	"Tanto": load("res://art/battle/gear/tanto.tres"),
	"Wakizashi": load("res://art/battle/gear/wakizashi.tres"),
	"Katana": load("res://art/battle/gear/katana.tres"),
	"Dai-katana": load("res://art/battle/gear/dai_katana.tres")
}
var passive := ""
var main_sword := ""
var off_sword := ""

func available_swords() -> Array[String]:
	var choices: Array[String] = []
	for item in SWORDS:
		if SWORDS[item].allows(job):
			choices.append(item)
	return choices

func reset_swords() -> void:
	var choices := available_swords()
	if choices.is_empty():
		passive = ""
		main_sword = ""
		off_sword = ""
		return
	if main_sword not in choices:
		main_sword = "Katana" if "Katana" in choices else choices[0]
	if passive == DOUBLE and off_sword not in choices:
		off_sword = "Wakizashi" if "Wakizashi" in choices else choices[0]

func sword(off := false) -> Weapon:
	return SWORDS.get(off_sword if off else main_sword)

func sword_art(off := false) -> Weapon.Art:
	var weapon := sword(off)
	return weapon.art if weapon else null

func dual() -> bool:
	return passive == DOUBLE and job in SWORD_JOBS and main_sword != "" and off_sword != ""

func select_passive(skill: String) -> bool:
	if skill == "":
		passive = ""
		off_sword = ""
		return true
	if skill != DOUBLE or skill not in mastered or job not in SWORD_JOBS:
		return false
	passive = skill
	reset_swords()
	return true

func equip_sword(item: String, off: bool) -> bool:
	if item not in available_swords() or (off and passive != DOUBLE):
		return false
	if off:
		off_sword = item
	else:
		main_sword = item
	return true

func sword_bonus(off: bool) -> int:
	var equipped := sword(off)
	return equipped.attack_bonus if equipped else 0

func sword_skill(item: String) -> String:
	return SWORDS[item].lesson(job,KITS[job])

func lessons() -> Array:
	var skills := [technique()]
	if job == "Shinobi" and equipment == "Crow cloak":
		skills.append(DOUBLE)
	for item in [main_sword,off_sword]:
		if item != "" and sword_skill(item) not in skills:
			skills.append(sword_skill(item))
	return skills

func mastery_gain(amount: int) -> int:
	return roundi(amount * (1.0 + intelligence * 0.05))

func gain_ap(amount: int) -> void:
	if amount <= 0:
		return
	var earned := mastery_gain(amount)
	for skill in lessons():
		if skill in mastered:
			continue
		var cost := DOUBLE_COST if skill == DOUBLE else AP_COST
		progress[skill] = mini(cost, progress.get(skill, 0) + earned)
		if progress[skill] == cost:
			mastered[skill] = job

func healing(skill: String) -> int:
	if skill in Goods.SUPPLIES:
		return Goods.SUPPLIES[skill][1]
	match skill:
		"Treatment", "Resuscitate": return 12 + intelligence * 4
		"Poultice", "Revive": return 8 + intelligence * 3
		"Mend", "Renew": return 6 + intelligence * 2
	return 0
