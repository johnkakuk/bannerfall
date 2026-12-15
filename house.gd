extends RefCounted

const Member = preload("res://character.gd")
const START := ["Ashigaru", "Archer", "Herbalist", "Monk", "Scout"]
const NAMES := ["Ren", "Haru", "Nao", "Aya", "Jiro", "Sora"]
const SKILLS := {
	"Warfare":"House EXP", "Diplomacy":"Recruitment chance",
	"Espionage":"Rival intelligence", "Commerce":"Trade prices",
	"Stewardship":"Territory income", "Craftsmanship":"Equipment access",
	"Medicine":"Shorter KO recovery", "Training":"Retainer EXP and AP"
}
var rng := RandomNumberGenerator.new()
var roster: Array[Member] = []
var events: Array[String] = []
var ranks: Dictionary = {}
var injured: Dictionary = {}
var level := 1
var experience := 0
var points := 0
var candidate: Member
var funds := 100
var stock := {}
const ERRANDS := {
	"Mountain herbs":["travel days",3,"Medicine",45,"Gather herbs for the hillside clinic."],
	"Cipher hunt":["enemies defeated",4,"Espionage",65,"Decode the orders our patrols recover."],
	"Drill instructor":["victories",2,"Training",85,"Teach our recruits the lessons of the field."]
}
var dispatch := ""
var away_index := -1
var completed := 0
var report := ""

func away(unit: Member) -> bool:
	return away_index >= 0 and roster[away_index] == unit

func can_send(index: int, day: int) -> bool:
	return dispatch == "" and index > 0 and index < roster.size() and remaining(roster[index],day) == 0

func send(title: String, index: int, day: int) -> bool:
	if title not in ERRANDS or not can_send(index,day):
		return false
	away_index = index
	dispatch = title
	completed = 0
	report = ""
	return true

func recall() -> void:
	dispatch = ""
	away_index = -1
	completed = 0

func advance_dispatch(metric: String, amount: int) -> void:
	if dispatch == "" or ERRANDS[dispatch][0] != metric:
		return
	var task: Array = ERRANDS[dispatch]
	completed += amount
	if completed >= task[1]:
		var u := roster[away_index]
		funds += task[3]
		mission(20,25,[u],task[2])
		report = "%s returned   •   +%d coins   •   +1 %s" % [u.title,task[3],task[2]]
		recall()

var territories: Array[int] = []

func daily_income() -> int:
	return territories.size() * (2 + ranks.Stewardship)

var contract := ""
const JOBS := {
	"Shrine escort":{"site":2,"level":1,"cap":4,"pay":60,"bonus":"Diplomacy","needs":{},"note":"Guard the pilgrims on the steps of Nara."},
	"The ferry toll":{"site":3,"level":1,"cap":4,"pay":70,"bonus":"Stewardship","needs":{},"note":"Drive the tax collectors off the bridges."},
	"Stolen timber":{"site":4,"level":2,"cap":4,"pay":85,"bonus":"Craftsmanship","needs":{},"note":"Recover the carpenters’ cedar from the grove."},
	"Salt and silk":{"site":1,"level":2,"cap":6,"pay":120,"bonus":"Commerce","needs":{"Diplomacy":2},"note":"Break the blockade of the merchant quarter."},
	"Snowbound":{"site":13,"level":3,"cap":4,"pay":150,"bonus":"Training","needs":{"Stewardship":2},"note":"Open a winter road for the mountain villages."},
	"Harima watch":{"site":17,"level":1,"cap":4,"pay":80,"bonus":"Stewardship","needs":{},"claim":true,"note":"Secure the western fields for your house."},
	"Aki stockade":{"site":18,"level":2,"cap":4,"pay":115,"bonus":"Warfare","needs":{"Stewardship":2},"claim":true,"note":"Raise your standard over the forest road."},
	"Musashi levy":{"site":14,"level":3,"cap":6,"pay":175,"bonus":"Espionage","needs":{"Warfare":2},"claim":true,"note":"Take command of the northern grain route."}
}

func offered(title: String) -> bool:
	return contract == "" and title in JOBS and JOBS[title].site not in territories and eligible(JOBS[title].level,JOBS[title].needs)

func objective() -> int:
	return JOBS[contract].site if contract != "" else -1

func spare(item: String) -> int:
	var count: int = stock.get(item,0)
	for u in roster:
		if u.accessory == item:
			count -= 1
	return count

func equip_accessory(u: Member, item: String) -> bool:
	if u not in roster or (item != "" and item != u.accessory and spare(item) < 1):
		return false
	u.accessory = item
	return true

func price(item: String, selling: bool) -> int:
	var adjustment: float = (ranks.Commerce-1)*0.0025
	return roundi(Member.Goods.ITEMS[item][0]*((0.4+adjustment) if selling else (1.0-adjustment)))

func can_trade(item: String, selling: bool) -> bool:
	if not Member.Goods.ITEMS.has(item):
		return false
	return spare(item) > 0 if selling else funds >= price(item,false)

func trade(item: String, selling: bool) -> bool:
	if not can_trade(item,selling):
		return false
	var count := -1 if selling else 1
	funds -= count*price(item,selling)
	stock[item] = stock.get(item,0)+count
	return true

func _init() -> void:
	for key in SKILLS:
		ranks[key] = 1
	for i in NAMES.size():
		roster.append(Member.new(NAMES[i], START[maxi(i - 1, 0)], rng))

func cost(key: String) -> int:
	return ceili((ranks[key] + 1) / 20.0)

func invest(key: String) -> bool:
	if key not in ranks or ranks[key] >= 99 or points < cost(key):
		return false
	points -= cost(key)
	ranks[key] += 1
	return true

func eligible(min_level: int, requirements: Dictionary) -> bool:
	for key in requirements:
		if ranks.get(key, 0) < requirements[key]:
			return false
	return level >= min_level

func duration() -> int:
	var days := 7
	for threshold in [10, 20, 35, 50, 70, 90]:
		if ranks.Medicine >= threshold:
			days -= 1
	return days

func remaining(unit: Member, day: int) -> int:
	if unit not in injured:
		return 0
	return maxi(0, injured[unit] + duration() - day)

func trained(amount: int) -> int:
	return roundi(amount * (1.0 + 0.02 * (ranks.Training - 1)))

func mission(xp: int, ap: int, team: Array, bonus := "") -> void:
	if bonus in ranks:
		ranks[bonus] = mini(99, ranks[bonus] + 1)
	for member in team:
		member.gain_ap(trained(ap))
	experience += roundi(xp * (1.0 + 0.02 * (ranks.Warfare - 1)))
	while experience >= 100 and level < 99:
		experience -= 100
		level += 1
		points += 1
	if level == 99:
		experience = 0

func finish(team: Array, knocked_out: Array, day: int, won: bool, region: int) -> void:
	for member in knocked_out:
		if member in team:
			injured[member] = day
	if not won:
		return
	points += 1
	mission(50, 30, team)
	if rng.randf() < 0.2 + (ranks.Diplomacy - 1) * 0.005:
		candidate = recruit(region)

func recruit(region: int) -> Member:
	var names := ["Kei", "Yuki", "Akira", "Rin", "Gen", "Tama", "Jun", "Kaede"]
	var job: String = START[rng.randi_range(0, START.size() - 1)]
	var name_index := (region + rng.randi_range(0, 3)) % names.size()
	var unit := Member.new(names[name_index], job, rng)
	unit.gain_exp(maxi(0, level - 1 + rng.randi_range(-2, 1)) * 100)
	# Follow the same mastery gates as the player, including story requirements.
	for step in mini(10, floori(unit.level / 3.0)):
		var choices := []
		for target in Member.PROFILES:
			if unit.missing(target, events) == "":
				for item in Member.KITS[target]:
					if Member.KITS[target][item] not in unit.mastered:
						choices.append([target, item])
		var choice: Array = choices[rng.randi_range(0, choices.size() - 1)]
		unit.change_job(choice[0], events)
		unit.equip(choice[1])
		unit.gain_ap(Member.AP_COST)
		unit.select_secondary(unit.technique())
	var items: Array = Member.KITS[unit.job].keys()
	unit.equip(items[rng.randi_range(0, items.size() - 1)])
	return unit

func decide(accept: bool) -> void:
	if candidate != null and accept:
		roster.append(candidate)
	candidate = null
