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
	return territories.size() * (2 + ranks.Stewardship) + schools() * (5 + ranks.Training)

const COMPANIES := ["Guard","Outriders","Vanguard"]
const COMPANIONS := [
	["Ashigaru","Monk","Herbalist","Archer","Scout"],
	["Scout","Archer","Monk","Scout","Herbalist"],
	["Archer","Ashigaru","Scout","Herbalist","Monk"]
]
const VETERANS := {"Ashigaru":"Samurai","Monk":"Warrior Monk","Herbalist":"Physician","Archer":"Sniper","Scout":"Shinobi"}
const CAPTAINS := ["Kensei","Spymaster","Gunner"]

func company_jobs(company: int, count: int) -> Array:
	var jobs: Array = COMPANIONS[company].slice(0,count)
	for i in jobs.size():
		if level >= 4+i*2:
			jobs[i] = VETERANS[jobs[i]]
	var captain: String = CAPTAINS[company]
	if level >= 12 and Member.MILESTONES[captain] in events and not jobs.is_empty():
		jobs[0] = captain
	return jobs

func schools() -> int:
	return int("First school" in events) + int("Sendai school" in events)

func unlocked(job: Dictionary) -> bool:
	return job.get("event","") not in events and job.site not in territories and (not job.has("after") or job.after in events)

var contract := ""
const JOBS := {
	"Shrine escort":{"site":2,"level":1,"cap":4,"pay":60,"bonus":"Diplomacy","needs":{},"note":"Guard the pilgrims on the steps of Nara."},
	"The ferry toll":{"site":3,"level":1,"cap":4,"pay":70,"bonus":"Stewardship","needs":{},"note":"Drive the tax collectors off the bridges."},
	"Stolen timber":{"site":4,"level":2,"cap":4,"pay":85,"bonus":"Craftsmanship","needs":{},"note":"Recover the carpenters’ cedar from the grove."},
	"Salt and silk":{"site":1,"level":2,"cap":6,"pay":120,"bonus":"Commerce","needs":{"Diplomacy":2},"note":"Break the blockade of the merchant quarter."},
	"Snowbound":{"site":13,"level":3,"cap":4,"pay":150,"bonus":"Training","needs":{"Stewardship":2},"note":"Open a winter road for the mountain villages."},
	"Harima watch":{"site":17,"level":1,"cap":4,"pay":80,"bonus":"Stewardship","needs":{},"claim":true,"note":"Secure the western fields for your house."},
	"Aki stockade":{"site":18,"level":2,"cap":4,"pay":115,"bonus":"Warfare","needs":{"Stewardship":2},"claim":true,"note":"Raise your standard over the forest road."},
	"Musashi levy":{"site":14,"level":3,"cap":6,"pay":175,"bonus":"Espionage","needs":{"Warfare":2},"claim":true,"note":"Take command of the northern grain route."},
	"The first school":{"site":0,"level":2,"cap":4,"pay":90,"bonus":"Training","needs":{"Training":3},"event":"First school","note":"Defend the school gates. Opens Kensei."},
	"Northern school":{"site":11,"level":4,"cap":6,"pay":180,"bonus":"Training","needs":{"Training":6},"event":"Sendai school","after":"First school","note":"Help the first pupils open a second school."},
	"Borrowed crest":{"site":4,"level":1,"cap":4,"pay":75,"bonus":"Espionage","needs":{},"event":"Stolen seal","note":"Follow the false collectors to Iga."},
	"Paper shadows":{"site":19,"level":3,"cap":6,"pay":150,"bonus":"Diplomacy","needs":{"Espionage":2},"event":"Shinobi mission","after":"Stolen seal","note":"Find the shinobi courier in Kumano."},
	"Ships at dawn":{"site":22,"level":5,"cap":6,"pay":230,"bonus":"Commerce","needs":{"Diplomacy":3},"event":"Portuguese arrival","after":"Shinobi mission","note":"Keep the harbor open for the foreign ship."},
	"A blue banner":{"site":16,"level":6,"cap":6,"pay":300,"bonus":"Warfare","needs":{"Warfare":3},"event":"Captain","after":"Portuguese arrival","points":3,"note":"Lead the company at Fuji. Earn your command."},
	"North wind":{"site":8,"level":7,"cap":6,"pay":320,"bonus":"Stewardship","needs":{},"after":"Captain","claim":true,"team":["Samurai","Gunner","Warrior Monk","Monk","Sniper","Scout"],"note":"Claim the northern crossing at Tsugaru."},
	"Cold water":{"site":7,"level":8,"cap":6,"pay":350,"bonus":"Medicine","needs":{"Medicine":3},"after":"Captain","claim":true,"team":["Spymaster","Physician","Shinobi","Sniper","Monk","Samurai"],"note":"Secure both banks of the Ishikari."}
}

const CHAPTERS := {
	"Borrowed crest":{
		"leader":"Masa","team":["Scout","Ashigaru","Archer"],
		"orders":["The men at the inn carried our seal. I put it away myself.","Masa knows who made the copy. Bring him back alive."],
		"ending":["Masa carried a list of names in his sleeve. Mine was first.","The paper came from a mill in the hills of Kumano."],
		"reward":"New lead    /    Paper shadows"},
	"Paper shadows":{
		"leader":"Kiri","team":["Shinobi","Scout","Sniper","Shinobi","Monk"],
		"orders":["A shinobi slipped into my rooms and left the other half","of that list. Kiri has the original. Find out what she wants."],
		"ending":["Those names belong to men who refused to sell the port.","Kiri offers us her network in exchange for their safety."],
		"reward":"Spymaster    /    Story requirement met"},
	"Ships at dawn":{
		"leader":"Genzo","team":["Samurai","Archer","Warrior Monk","Sniper","Physician"],
		"orders":["Kiri saw Genzo ride into Hakata before dawn.","He means to seize the ship and blame the men on that list."],
		"ending":["The Portuguese merchants have come ashore with firearms.","Our lord sent for his finest archers to meet them."],
		"reward":"Gunner    /    Story requirement met"},
	"A blue banner":{
		"leader":"Iwao","team":["Samurai","Warrior Monk","Gunner","Physician","Sniper","Shinobi"],
		"orders":["Iwao has taken the pass. Take six of our best to Fuji.","You choose the ground. This is your command, Ren."],
		"ending":["My lord handed me his blue banner. For once, I had","nothing to say. The men were already calling me Captain."],
		"reward":"Captain    /    +3 House Points    •    Northern territories"}
}

func offered(title: String) -> bool:
	return contract == "" and title in JOBS and unlocked(JOBS[title]) and eligible(JOBS[title].level,JOBS[title].needs)

func rank_title() -> String:
	return "Captain" if "Captain" in events else "Retainer"

func objective() -> int:
	return JOBS[contract].site if contract != "" else -1

func spare(item: String) -> int:
	var count: int = stock.get(item,0)
	for u in roster:
		if u.accessory == item:
			count -= 1
	return count

func equip_accessory(u: Member, item: String) -> bool:
	if (item != "" and item not in Member.Goods.ITEMS) or u not in roster or (item != "" and item != u.accessory and spare(item) < 1):
		return false
	u.accessory = item
	return true

func price(item: String, selling: bool) -> int:
	var adjustment: float = (ranks.Commerce-1)*0.0025
	return roundi(Member.Goods.price(item)*((0.4+adjustment) if selling else (1.0-adjustment)))

func can_trade(item: String, selling: bool) -> bool:
	if item not in Member.Goods.catalog():
		return false
	if selling:
		return spare(item) > 0
	return ranks.Craftsmanship >= Member.Goods.RANK.get(item,1) and funds >= price(item,false)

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
	var items: Array = Member.KITS[unit.job].keys()
	unit.equip(items[rng.randi_range(0, items.size() - 1)])
	var alternatives := unit.mastered.keys()
	alternatives.erase(unit.technique())
	alternatives.erase(Member.DOUBLE)
	if not alternatives.is_empty():
		unit.select_secondary(alternatives[rng.randi_range(0,alternatives.size()-1)])
	return unit

func can_dismiss(index: int) -> bool:
	return index > 0 and index < roster.size() and index != away_index

func dismiss(index: int) -> bool:
	if not can_dismiss(index):
		return false
	var member := roster[index]
	injured.erase(member)
	member.accessory = ""
	roster.remove_at(index)
	if away_index > index:
		away_index -= 1
	return true

func decide(accept: bool) -> void:
	if candidate != null and accept:
		roster.append(candidate)
	candidate = null

func benefit(key: String, step := 0) -> String:
	var rank: int = ranks[key]+step
	match key:
		"Warfare": return "House EXP    +%d%%" % (2*(rank-1))
		"Diplomacy": return "Recruitment    %.1f%%" % (20+0.5*(rank-1))
		"Commerce": return "Buy less, sell higher    %.2f%%" % (0.25*(rank-1))
		"Training": return "EXP and AP   +%d%%    •    Tuition   %d per school" % [2*(rank-1),5+rank]
		"Stewardship": return "Territory income    %d per day, per site" % (2+rank)
		"Medicine": return "Recovery    %d days" % duration()
		"Espionage":
			if rank >= 4:
				return "Rival roster and departure"
			if rank >= 3:
				return "Rival roster"
			return "Rival level" if rank >= 2 else "Rival positions"
		"Craftsmanship": return "Outfitter    %d accessories" % (6+int(rank>=2)+int(rank>=4))
	return ""

func next_goal(key: String) -> String:
	var rank: int = ranks[key]
	match key:
		"Medicine":
			for threshold in [10,20,35,50,70,90]:
				if rank < threshold:
					return "Rank %d    •    Recovery drops to %d days" % [threshold,duration()-1]
		"Craftsmanship":
			for item in Member.Goods.RANK:
				if rank < Member.Goods.RANK[item]:
					return "Rank %d    •    %s" % [Member.Goods.RANK[item],item]
		"Espionage":
			if rank < 2:
				return "Rank 2    •    Rival level and company"
			if rank == 2:
				return "Rank 3    •    Rival roster"
			if rank == 3:
				return "Rank 4    •    Rival departure"
	for title in JOBS:
		var job: Dictionary = JOBS[title]
		if key in job.needs and rank < job.needs[key]:
			return "Rank %d    •    %s    /    House Lv %d" % [job.needs[key],title,job.level]
	if key in ["Espionage","Medicine","Craftsmanship"]:
		return "All current benefits unlocked"
	return "Next    •    "+benefit(key,1) if rank < 99 else "Maximum rank"
