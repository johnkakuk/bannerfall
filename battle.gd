extends RefCounted

const Member = preload("res://character.gd")
const House = preload("res://house.gd")
enum Setup { NORMAL, QUICK_WIN, QUICK_DEFEAT, DUEL }
const BOARD := Rect2i(0,0,9,8)
const DIRECTIONS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const ROWS := [3,4,2,5,1,6]
const DUEL_ROWS := [3,5,1]
const REACH := {
	"Long shot":5, "Sure shot":4, "Far sight":6, "Pierce":5, "Volley":4,
	"Deadeye":5, "Rush":3, "Shadow":3, "Ambush":2, "Extort":2,
	"Poultice":3, "Mend":2, "Renew":3, "Treatment":4, "Revive":2, "Resuscitate":3
}
const CRITICAL_PERCENT := 10
const CRITICAL_MULTIPLIER := 1.5
const POWER := {
	"Heavy blow":1.45, "Palm strike":1.25, "Cleave":1.5, "Pierce":1.2,
	"Mountain fist":1.6, "Twin strike":1.7, "Ambush":1.25, "Sunrise":2.0,
	"Moonfall":1.8, "Shadow":1.6, "Volley":1.2, "Deadeye":1.4
}

class Fighter:
	var member: Member
	var enemy: bool
	var pos: Vector2i
	var hp: int
	var ready := 0.0
	var robbed := false
	var facing := Vector2i.RIGHT

	func _init(u: Member, rival: bool, row: int) -> void:
		member = u
		enemy = rival
		hp = member.max_hp()
		pos = Vector2i(5 if rival else 1,row)
		facing = Vector2i.LEFT if rival else Vector2i.RIGHT
		advance()

	func advance() -> void:
		ready += 100.0 / member.speed()

var house: House
var team: Array
var day: int
const Terrain = preload("res://terrain.gd")
var terrain: Terrain
var region: int
var units: Array[Fighter] = []
var active: Fighter
var origin: Vector2i
var result := ""
var impact_amount := 0
var follow_up: Fighter
var lesson_gains := {}
var impact_loot := 0
var missed := false
var critical := false
var acted := false
var move_committed := false
var turns := 0
var earned_exp := {}
var earned_ap := {}
var house_xp := 0
var house_points := 0
var coins := 0
var commission := ""
var previous: Dictionary = {}
var moved := false

func _init(owner: House, selected: Array, today: int, site: int, setup := Setup.NORMAL, assignment := "", company := -1) -> void:
	var ambush := setup == Setup.QUICK_DEFEAT
	house = owner
	team = selected.duplicate()
	day = today
	region = site
	if assignment != "" and assignment == house.contract and house.objective() == site:
		commission = assignment
	terrain = Terrain.new(site)
	if selected.is_empty():
		return # Snapshot restoration supplies the complete turn order.
	for i in team.size():
		var ally := Fighter.new(team[i],false,ROWS[i])
		if setup == Setup.DUEL:
			ally.pos.y = DUEL_ROWS[i]
		if ambush:
			ally.hp = 1
		units.append(ally)
		earned_exp[team[i]] = 0
	# Keep the playtest skirmish short by leaving the healer out.
	var level := house.level
	if commission != "":
		level = House.JOBS[commission].level
	var count := 3 if setup != Setup.NORMAL else maxi(1,team.size()-1)
	if commission != "":
		var job_spec: Dictionary = House.JOBS[commission]
		if commission in House.CHAPTERS:
			count = House.CHAPTERS[commission].team.size()
		elif job_spec.has("team"):
			count = job_spec.team.size()
		else:
			count = job_spec.cap-1
	var patrol := house.company_jobs(company,count) if company >= 0 and commission == "" and setup == Setup.NORMAL else []
	for i in count:
		var job: String = "Monk" if setup in [Setup.QUICK_WIN,Setup.DUEL] and i == 2 else House.START[i%House.START.size()]
		if not patrol.is_empty():
			job = patrol[i]
		if ambush:
			job = "Archer"
		var title: String = ["Toru","Isao","Chiyo","Riku","Mei","Ken"][i]
		if commission in House.CHAPTERS:
			var chapter: Dictionary = House.CHAPTERS[commission]
			job = chapter.team[i]
			if i == 0:
				title = chapter.leader
		elif commission != "" and House.JOBS[commission].has("team"):
			job = House.JOBS[commission].team[i]
		var rival := Member.new(title,job,house.rng)
		rival.gain_exp((level-1)*100)
		if not patrol.is_empty():
			var choices: Array = Member.KITS[job].keys()
			rival.equip(choices[(company+i)%choices.size()])
		var fighter := Fighter.new(rival,true,ROWS[i])
		if ambush:
			rival.equipment = "Hawk crest"
			fighter.ready = 0.0
		elif setup == Setup.DUEL:
			fighter.pos = Vector2i(2,DUEL_ROWS[i])
			rival.strength += 6
			fighter.hp = rival.max_hp()
		elif setup == Setup.QUICK_WIN:
			fighter.hp = 1
		elif i in [1,2]:
			fighter.pos.x += 1
		units.append(fighter)
	# The ambush gives Red Pine the opening volley. Speed resumes thereafter.
	if not ambush:
		units[0].ready = 0.0
	next_turn()

func leader() -> Fighter:
	return units[team.size()] if commission in House.CHAPTERS else null

func objective_text() -> String:
	if region == -1:
		return "Face the stranger" if units.size() == 2 else "Defeat the collectors"
	if leader():
		return "Defeat "+leader().member.title
	return "Defeat Red Pine House" if commission == "" else "Defeat all enemies"

func next_turn() -> void:
	active = null
	var allies := false
	var enemies := false
	for f in units:
		if f.hp <= 0:
			continue
		if f.enemy:
			enemies = true
		else:
			allies = true
		if active == null or f.ready < active.ready:
			active = f
	if not allies or not enemies:
		finish("Victory" if allies else "Defeat")
		return
	origin = active.pos
	moved = false
	acted = false
	move_committed = false
	turns += 1

func finish(outcome: String) -> void:
	if result != "":
		return
	result = outcome
	if region == -1:
		return
	var down := []
	for f in units:
		if not f.enemy and f.hp == 0:
			down.append(f.member)
	var old_exp := house.level*100 + house.experience
	var old_points := house.points
	for u in team:
		lesson_gains[u] = {}
		for lesson in u.lessons():
			lesson_gains[u][lesson] = u.progress.get(lesson,0)
	if outcome == "Victory":
		var purse := 25+5*house.level
		house.funds += purse
		coins += purse
	house.finish(team,down,day,outcome == "Victory",region)
	if outcome == "Victory" and commission != "" and commission == house.contract:
		var job: Dictionary = House.JOBS[commission]
		house.mission(25,10,team,job.bonus)
		if job.has("event") and job.event not in house.events:
			house.events.append(job.event)
		if job.get("claim",false) and region not in house.territories:
			house.territories.append(region)
		house.points += job.get("points",0)
		house.funds += job.pay
		coins += job.pay
		house.contract = ""
	var defeated := 0
	for fighter in units:
		if fighter.enemy and fighter.hp == 0:
			defeated += 1
	house.advance_dispatch("enemies defeated",defeated)
	if outcome == "Victory":
		house.advance_dispatch("victories",1)
	house_xp = house.level*100 + house.experience - old_exp
	house_points = house.points - old_points
	for u in team:
		for lesson in lesson_gains[u]:
			lesson_gains[u][lesson] = u.progress.get(lesson,0) - lesson_gains[u][lesson]
		earned_ap[u] = lesson_gains[u][u.technique()]

func at(cell: Vector2i) -> Fighter:
	for f in units:
		if f.pos == cell:
			return f
	return null

func distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x-b.x) + absi(a.y-b.y)

func elevation(cell: Vector2i) -> int:
	return terrain.elevation(cell)

func passable(cell: Vector2i, dest: Vector2i) -> bool:
	if not BOARD.has_point(dest) or terrain.water(dest) or absi(elevation(cell)-elevation(dest)) > 1:
		return false
	var occupant := at(dest)
	return occupant == null or occupant.hp == 0 or occupant.enemy == active.enemy

func reachable() -> Array[Vector2i]:
	var cells: Array[Vector2i] = [origin]
	var stops: Array[Vector2i] = [origin]
	previous = {origin:origin}
	var depth := {origin:0}
	for cell in cells:
		if depth[cell] >= active.member.movement():
			continue
		for dir in DIRECTIONS:
			var dest: Vector2i = cell + dir
			if dest not in depth and passable(cell,dest):
				previous[dest] = cell
				depth[dest] = depth[cell]+1
				cells.append(dest)
				if at(dest) == null:
					stops.append(dest)
	return stops

func path_to(cell: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if cell not in reachable():
		return path
	while cell != origin:
		path.push_front(cell)
		cell = previous[cell]
	path.push_front(origin)
	return path

func move(cell: Vector2i) -> bool:
	if moved or cell not in reachable() or result != "":
		return false
	active.pos = cell
	moved = true
	return true

func undo() -> void:
	if move_committed or result != "":
		return
	active.pos = origin
	moved = false

func actions() -> Array:
	var u := active.member
	var list := ["Attack",u.technique()]
	if u.secondary != "" and u.secondary not in list:
		list.append(u.secondary)
	list.append("Wait")
	return list

func supplies() -> Array:
	var available := []
	if active.enemy or region == -1:
		return available
	for item in Member.Goods.SUPPLIES:
		if house.stock.get(item,0) > 0:
			available.append(item)
	return available

func reach(skill: String) -> int:
	if skill == "Attack" and active.member.job in ["Archer","Sniper","Gunner"]:
		return 4
	return REACH.get(skill,1)

func valid(skill: String, target: Fighter) -> bool:
	if target == null or target not in units or (skill not in actions() and skill not in supplies()) or result != "":
		return false
	if skill == "Wait":
		return target == active
	if acted or distance(active.pos,target.pos) > reach(skill):
		return false
	if active.member.healing(skill) > 0:
		if target.enemy != active.enemy:
			return false
		if skill in ["Revive","Resuscitate","Smelling salts"]:
			return target.hp == 0
		return target.hp > 0 and target.hp < target.member.max_hp()
	return target.enemy != active.enemy and target.hp > 0

func accuracy(skill: String, target: Fighter) -> int:
	if skill in ["Sure shot","Resolve","Deadeye"] or active.member.healing(skill) > 0:
		return 100
	var delta := active.pos - target.pos
	var side := delta.x * target.facing.x + delta.y * target.facing.y
	var bonus := 15 if side < 0 else (7 if side == 0 else 0)
	return clampi(active.member.accuracy()-target.member.evasion()+bonus,55,100)

func paired(skill: String) -> bool:
	return skill == "Attack" and active.member.dual()

func amount(skill: String, target: Fighter) -> int:
	var total := hit_amount(skill,target)
	if paired(skill):
		total += hit_amount(skill,target,true)
	return total

func hit_amount(skill: String, target: Fighter, off := false) -> int:
	var heal := active.member.healing(skill)
	if heal > 0:
		return mini(target.member.max_hp()-target.hp,heal)
	var height := elevation(active.pos)-elevation(target.pos)
	var base := active.member.attack(off)-target.member.defense()*0.75
	return maxi(1,roundi(base*POWER.get(skill,1.0)*(1.0+height*0.1)))

func projected_hp(skill: String, target: Fighter) -> int:
	var value := amount(skill,target)
	if active.member.healing(skill) > 0:
		return target.hp + value
	return maxi(0,target.hp-value)

static func toward(delta: Vector2i) -> Vector2i:
	if absi(delta.x) >= absi(delta.y):
		return Vector2i(signi(delta.x),0)
	return Vector2i(0,signi(delta.y))

func resolve(skill: String, target: Fighter) -> bool:
	if not begin_action(skill,target):
		return false
	if follow_up != null:
		complete_pair()
	return true

# The view advances one contact at a time. Simulations resolve both immediately.
func begin_action(skill: String, target: Fighter) -> bool:
	if skill == "Wait" or not valid(skill,target):
		return false
	acted = true
	move_committed = moved
	if skill in Member.Goods.SUPPLIES:
		house.stock[skill] -= 1
	hit(skill,target,false)
	if paired(skill) and target.hp > 0:
		follow_up = target
	else:
		finish_action()
	return true

func complete_pair() -> void:
	if follow_up == null:
		return
	hit("Attack",follow_up,true)
	follow_up = null
	finish_action()

func hit(skill: String, target: Fighter, off: bool) -> void:
	var u := active.member
	missed = false
	critical = false
	impact_loot = 0
	impact_amount = 0
	var value := hit_amount(skill,target,off)
	if u.healing(skill) > 0:
		target.hp += value
		target.ready = maxf(target.ready,active.ready)
		impact_amount = value
	else:
		missed = house.rng.randi_range(1,100) > accuracy(skill,target)
		if missed:
			target.facing = toward(active.pos-target.pos)
		else:
			critical = house.rng.randi_range(1,100) <= CRITICAL_PERCENT
			if critical:
				value = roundi(value*CRITICAL_MULTIPLIER)
			target.hp = maxi(0,target.hp-value)
			impact_amount = -value
			if skill == "Shove" and target.hp > 0:
				var dest := target.pos + (target.pos-active.pos)
				if at(dest) == null and passable(target.pos,dest):
					target.pos = dest
			if skill in ["Steal","Extort"] and not active.enemy and not target.robbed:
				target.robbed = true
				var loot := u.dexterity * (2 if skill == "Extort" else 1)
				house.funds += loot
				coins += loot
				impact_loot = loot

func finish_action() -> void:
	var u := active.member
	if not active.enemy and region != -1:
		var xp := house.trained(20)
		earned_exp[u] += xp
		u.gain_exp(xp)
	if leader() and leader().hp == 0:
		finish("Victory")
		return
	for f in units:
		if f.enemy != active.enemy and f.hp > 0:
			return
	finish("Defeat" if active.enemy else "Victory")

func end_turn() -> void:
	if result == "":
		active.advance()
		next_turn()

func act(skill: String, target: Fighter) -> bool:
	if not moved or not valid(skill,target):
		return false
	if skill != "Wait":
		resolve(skill,target)
	end_turn()
	return true

func enemy_destination() -> Vector2i:
	# Search beyond this turn so rivals can take detours around occupied cells.
	var cells: Array[Vector2i] = [origin]
	var parent := {origin:origin}
	for cell in cells:
		for f in units:
			if f.enemy or f.hp == 0 or distance(cell,f.pos) > reach("Attack"):
				continue
			if cell != origin and at(cell) != null:
				continue
			var path: Array[Vector2i] = [cell]
			while path.back() != origin:
				path.append(parent[path.back()])
			# Back up along this route if the last step would stack units.
			for i in range(maxi(0,path.size()-1-active.member.movement()),path.size()):
				if path[i] == origin or at(path[i]) == null:
					return path[i]
		for dir in DIRECTIONS:
			var dest: Vector2i = cell + dir
			if dest not in parent and passable(cell,dest):
				parent[dest] = cell
				cells.append(dest)
	return origin

func best_action() -> Array:
	var best := -1
	var decision := ["Wait",active]
	for skill in actions():
		if skill == "Wait":
			continue
		for f in units:
			if not valid(skill,f):
				continue
			var value := amount(skill,f)
			var score := value * accuracy(skill,f)
			if f.enemy:
				score = value * 80
			elif f.hp <= value:
				score += 5000
			if score > best:
				best = score
				decision = [skill,f]
	return decision

func enemy_turn() -> void:
	if not active.enemy or result != "":
		return
	move(enemy_destination())
	var decision := best_action()
	act(decision[0],decision[1])
