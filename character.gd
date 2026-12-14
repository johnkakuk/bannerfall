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
	equipment = KITS[job].keys()[0]
	rng = random
	var base: Vector4i = PROFILES[job]
	strength = base.x + rng.randi_range(-1, 1)
	agility = base.y + rng.randi_range(-1, 1)
	dexterity = base.z + rng.randi_range(-1, 1)
	intelligence = base.w + rng.randi_range(-1, 1)

func max_hp() -> int:
	return 16 + strength * 4

func attack() -> int:
	return strength * 2 + agility + dexterity

func defense() -> int:
	return strength + agility

func speed() -> int:
	return 8 + agility

func accuracy() -> int:
	return 85 + dexterity * 2

func evasion() -> int:
	return agility * 2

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
	if skill != "" and skill not in mastered:
		return false
	secondary = skill
	return true

func gain_ap(amount: int) -> void:
	var skill := technique()
	if skill in mastered or amount <= 0:
		return
	var earned := roundi(amount * (1.0 + intelligence * 0.05))
	progress[skill] = mini(AP_COST, progress.get(skill, 0) + earned)
	if progress[skill] == AP_COST:
		mastered[skill] = job

func healing(skill: String) -> int:
	match skill:
		"Treatment", "Resuscitate": return 12 + intelligence * 4
		"Poultice", "Revive": return 8 + intelligence * 3
		"Mend", "Renew": return 6 + intelligence * 2
	return 0
