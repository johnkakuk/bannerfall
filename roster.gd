extends RefCounted

const House = preload("res://house.gd")
const Member = preload("res://character.gd")
const TABS := ["Retainers", "Jobs", "Equipment", "Abilities", "House"]
var house: House
var opened := false
var tab := 0
var index := 0
var row := 0

func _init(owner: House) -> void:
	house = owner

func options() -> Array:
	var unit := house.roster[index]
	match tab:
		1: return Member.PROFILES.keys()
		2: return Member.KITS[unit.job].keys()
		3: return ["None"] + unit.mastered.keys()
		4: return House.SKILLS.keys()
	return house.roster

func handle(event: InputEvent) -> void:
	var unit := house.roster[index]
	if event.is_action_pressed("back") or event.is_action_pressed("ledger"):
		opened = false
	for action in ["pan_north", "pan_south"]:
		if event.is_action_pressed(action):
			tab = posmod(tab + (1 if action == "pan_south" else -1), TABS.size())
			row = 0
	for action in ["west", "east"]:
		if event.is_action_pressed(action):
			index = posmod(index + (1 if action == "east" else -1), house.roster.size())
			row = 0
	for action in ["north", "south"]:
		if event.is_action_pressed(action):
			var delta := 1 if action == "south" else -1
			if tab == 0:
				index = posmod(index + delta, house.roster.size())
			else:
				row = posmod(row + delta, options().size())
	if event.is_action_pressed("accept_trip"):
		match tab:
			0: tab = 1
			1: unit.change_job(options()[row], house.events)
			2: unit.equip(options()[row])
			3: unit.select_secondary("" if row == 0 else options()[row])
			4: house.invest(options()[row])

func draw(w: Node2D) -> void:
	var u := house.roster[index]
	w.draw_rect(Rect2(0,0,640,360), Color("101e24aa"))
	w.panel(Rect2(20,16,600,328))
	for i in TABS.size():
		w.text_at(30 + 116*i,44,116,TABS[i],14,w.GOLD if i == tab else w.PAPER)
	w.draw_line(Vector2(34,56),Vector2(606,56),Color("ba9458"))
	var list := options()
	var active := index if tab == 0 else row
	var offset := clampi(active - 4, 0, maxi(0,list.size()-9))
	for i in range(offset,mini(list.size(), offset+9)):
		var y := 82 + 24*(i-offset)
		var label: String = list[i].title if tab == 0 else list[i]
		var color: Color = w.PAPER
		match tab:
			0: label += "   Lv %d" % list[i].level
			1:
				if u.missing(label,house.events) != "":
					color = Color("95a398")
				if label == u.job:
					label += "  •"
			2:
				if label == u.equipment:
					label += "  •"
			3:
				if label == u.secondary:
					label += "  •"
			4: label += "   %d" % house.ranks[label]
		if i == active:
			w.draw_rect(Rect2(40,y-17,186,23),Color("395451"))
			color = w.GOLD
		w.text_at(40,y,186,label,13,color)
	w.draw_line(Vector2(238,68),Vector2(238,298),Color("ba9458"))
	var lines: Array = []
	if tab == 4:
		var key: String = list[row]
		lines = ["House level %d    •    %d EXP" % [house.level,house.experience],
			"%d House Points" % house.points, key, House.SKILLS[key],
			"Maximum rank" if house.ranks[key] == 99 else "J   Invest %d points" % house.cost(key),
			"Recovery  %d days" % house.duration()]
	else:
		lines = ["%s   /   %s   •   Lv %d" % [u.title,u.job,u.level],
			"HP %d     EXP %d / 100" % [u.max_hp(),u.experience],
			"STR %d    AGI %d    DEX %d    INT %d" % [u.strength,u.agility,u.dexterity,u.intelligence],
			"ATK %d    DEF %d    Speed %d" % [u.attack(),u.defense(),u.speed()],
			"Accuracy %d    Evasion %d    Move %d" % [u.accuracy(),u.evasion(),u.movement()]]
		var item: String = list[row] if tab == 2 else u.equipment
		var skill: String = Member.KITS[u.job][item]
		lines.append("%s   /   %s   %d AP" % [item,skill,u.progress.get(skill,0)])
		lines.append("Secondary   /   " + ("None" if u.secondary == "" else u.secondary))
		if tab == 1:
			var locks := u.missing(list[row],house.events)
			lines.append("J   Change job" if locks == "" else locks)
		elif tab == 2:
			lines.append("J   Equip     •     Master at 100 AP")
		elif tab == 3:
			lines.append("J   Set secondary technique")
		else:
			var days := house.remaining(u,w.model.days)
			lines.append("Ready" if days == 0 else "Returns %s   /   %d days" % [w.model.calendar(days),days])
	if tab != 4:
		w.portraits.draw_face(w,u,Vector2(252,69),80,false,house.remaining(u,w.model.days)>0)
	for i in lines.size():
		var header := i < 3 and tab != 4
		w.text_at(336 if header else 244,87+i*28,270 if header else 364,lines[i],14 if i == 0 else 12,w.GOLD if i in [0,7] else w.PAPER)
	w.text_at(20,326,600,"Q E   Tab       A D   Retainer       W S   Select       J   Confirm       K   Close",12)
