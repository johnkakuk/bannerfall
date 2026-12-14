extends RefCounted

const Member = preload("res://character.gd")
const House = preload("res://house.gd")
const BOARD := Rect2i(0,0,8,6)
const DIRECTIONS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const ROWS := [2,3,1,4,0,5]
const REACH := {
	"Long shot":5, "Sure shot":4, "Far sight":6, "Pierce":5, "Volley":4,
	"Deadeye":5, "Rush":3, "Shadow":3, "Ambush":2, "Extort":2,
	"Poultice":3, "Mend":2, "Renew":3, "Treatment":4, "Revive":2, "Resuscitate":3
}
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

	func _init(u: Member, rival: bool, row: int) -> void:
		member = u
		enemy = rival
		hp = member.max_hp()
		pos = Vector2i(6 if rival else 1,row)
		advance()

	func advance() -> void:
		ready += 100.0 / member.speed()

var house: House
var team: Array
var day: int
var region: int
var units: Array[Fighter] = []
var active: Fighter
var origin: Vector2i
var result := ""
var message := "Move, then choose an action."
var moved := false

func _init(owner: House, selected: Array, today: int, site: int) -> void:
	house = owner
	team = selected.duplicate()
	day = today
	region = site
	for i in team.size():
		units.append(Fighter.new(team[i],false,ROWS[i]))
	for i in maxi(1,team.size()-1):
		var rival := Member.new("Rival %d" % (i+1),House.START[i],house.rng)
		rival.gain_exp((house.level-1)*100)
		units.append(Fighter.new(rival,true,ROWS[i]))
	next_turn()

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

func finish(outcome: String) -> void:
	if result != "":
		return
	result = outcome
	var down := []
	for f in units:
		if not f.enemy and f.hp == 0:
			down.append(f.member)
	house.finish(team,down,day,outcome == "Victory",region)

func at(cell: Vector2i) -> Fighter:
	for f in units:
		if f.pos == cell:
			return f
	return null

func distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x-b.x) + absi(a.y-b.y)

func reachable() -> Array[Vector2i]:
	var cells: Array[Vector2i] = [origin]
	var depth := {origin:0}
	for cell in cells:
		if depth[cell] >= active.member.movement():
			continue
		for dir in DIRECTIONS:
			var dest: Vector2i = cell + dir
			if BOARD.has_point(dest) and dest not in depth and at(dest) == null:
				depth[dest] = depth[cell]+1
				cells.append(dest)
	return cells

func move(cell: Vector2i) -> bool:
	if moved or cell not in reachable() or result != "":
		return false
	active.pos = cell
	moved = true
	return true

func undo() -> void:
	active.pos = origin
	moved = false

func actions() -> Array:
	var u := active.member
	var list := ["Attack",u.technique()]
	if u.secondary != "" and u.secondary not in list:
		list.append(u.secondary)
	list.append("Wait")
	return list

func reach(skill: String) -> int:
	if skill == "Attack" and active.member.job in ["Archer","Sniper","Gunner"]:
		return 4
	return REACH.get(skill,1)

func valid(skill: String, target: Fighter) -> bool:
	if target == null or skill not in actions() or result != "":
		return false
	if skill == "Wait":
		return target == active
	if distance(active.pos,target.pos) > reach(skill):
		return false
	if active.member.healing(skill) > 0:
		if target.enemy != active.enemy:
			return false
		if skill in ["Revive","Resuscitate"]:
			return target.hp == 0
		return target.hp > 0 and target.hp < target.member.max_hp()
	return target.enemy != active.enemy and target.hp > 0

func act(skill: String, target: Fighter) -> bool:
	if not moved or not valid(skill,target):
		return false
	var u := active.member
	var other := target.member
	if skill == "Wait":
		message = u.title + " waits."
	elif u.healing(skill) > 0:
		var restored := mini(other.max_hp()-target.hp,u.healing(skill))
		target.hp += restored
		target.ready = maxf(target.ready,active.ready)
		message = "%s   •   %s +%d HP" % [skill,other.title,restored]
	else:
		var chance := clampi(u.accuracy()-other.evasion(),55,98)
		var hit := skill in ["Sure shot","Resolve","Deadeye"] or house.rng.randi_range(1,100) <= chance
		var damage := maxi(1,roundi((u.attack()-other.defense()*0.75)*POWER.get(skill,1.0)))
		message = skill + "   •   Miss"
		if hit:
			target.hp = maxi(0,target.hp-damage)
			message = "%s   •   %s -%d HP" % [skill,other.title,damage]
			if skill == "Shove":
				var dest := target.pos + (target.pos-active.pos)
				if BOARD.has_point(dest) and at(dest) == null:
					target.pos = dest
			if skill in ["Steal","Extort"] and not active.enemy and not target.robbed:
				target.robbed = true
				var coins := u.dexterity * (2 if skill == "Extort" else 1)
				house.funds += coins
				message += "   +%d coins" % coins
	if not active.enemy and skill != "Wait":
		u.gain_exp(house.trained(20))
	active.advance()
	next_turn()
	return true

func enemy_turn() -> void:
	if not active.enemy or result != "":
		return
	# Search beyond this turn's movement so a detour around a KO is possible.
	var cells: Array[Vector2i] = [origin]
	var previous := {origin:origin}
	for cell in cells:
		for f in units:
			if f.enemy or f.hp == 0 or distance(cell,f.pos) > reach("Attack"):
				continue
			var path: Array[Vector2i] = [cell]
			while path.back() != origin:
				path.append(previous[path.back()])
			var steps := mini(active.member.movement(),path.size()-1)
			move(path[path.size()-1-steps])
			if not act("Attack",f):
				act("Wait",active)
			return
		for dir in DIRECTIONS:
			var dest: Vector2i = cell + dir
			if BOARD.has_point(dest) and dest not in previous and at(dest) == null:
				previous[dest] = cell
				cells.append(dest)
	move(origin)
	act("Wait",active)
