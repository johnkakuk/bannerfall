extends RefCounted

const House = preload("res://house.gd")
const Member = preload("res://character.gd")
const TABS := ["Retainers", "Jobs", "Equipment", "Abilities", "House"]
var house: House
var dismissing := false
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
		2:
			var items: Array = Member.KITS[unit.job].keys()
			if unit.job in Member.SWORD_JOBS:
				for slot in ["Main","Off"]:
					if slot == "Off" and not unit.dual():
						continue
					for sword in unit.available_swords():
						items.append(slot+" / "+sword)
			items.append("Wear / None")
			for accessory in Member.Goods.ITEMS:
				if house.stock.get(accessory,0) > 0:
					items.append("Wear / "+accessory)
			return items
		3:
			var skills := unit.mastered.keys()
			skills.erase(Member.DOUBLE)
			return ["None","Passive / None",Member.DOUBLE] + skills
		4: return House.SKILLS.keys()
	return house.roster

func handle(event: InputEvent) -> void:
	var unit := house.roster[index]
	if dismissing:
		if event.is_action_pressed("accept_trip"):
			house.dismiss(index)
			index = mini(index,house.roster.size()-1)
			dismissing = false
		elif event.is_action_pressed("back"):
			dismissing = false
		return
	if tab == 0 and event.is_action_pressed("dismiss") and house.can_dismiss(index):
		dismissing = true
		return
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
		if house.away(unit) and tab in [1,2,3]:
			return
		match tab:
			0: tab = 1
			1: unit.change_job(options()[row], house.events)
			2:
				var item: String = options()[row]
				if item.begins_with("Wear / "):
					house.equip_accessory(unit,"" if item == "Wear / None" else item.get_slice(" / ",1))
				elif item.contains(" / "):
					unit.equip_sword(item.get_slice(" / ",1),item.begins_with("Off"))
				else:
					unit.equip(item)
			3:
				if row in [1,2]:
					unit.select_passive("" if row == 1 else Member.DOUBLE)
				else:
					unit.select_secondary("" if row == 0 else options()[row])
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
			0:
				if house.away(list[i]):
					color = Color("95a398")
				elif house.remaining(list[i],w.model.days):
					color = Color("ff9681")
			1:
				if u.missing(label,house.events) != "":
					color = Color("95a398")
				if label == u.job:
					label += "  •"
			2:
				if label in [u.equipment,"Main / "+u.main_sword,"Off / "+u.off_sword,"Wear / "+("None" if u.accessory == "" else u.accessory)]:
					label += "  •"
			3:
				if i == 0:
					label = "Secondary / None"
				if i == 2 and (Member.DOUBLE not in u.mastered or u.job not in Member.SWORD_JOBS):
					color = Color("95a398")
				if label in [u.secondary,u.passive] or (i == 0 and u.secondary == "") or (i == 1 and u.passive == ""):
					label += "  •"
			4: label += "   %d" % house.ranks[label]
		if i == active:
			w.draw_rect(Rect2(40,y-17,186,23),Color("395451"))
			color = w.GOLD
		if tab == 0:
			preload("res://deployment.gd").draw_member(w,list[i],57,y)
			w.text_at(73,y,82,label,13,color)
			var state := "Lv %d" % list[i].level
			if house.away(list[i]):
				state = "Away"
			elif house.remaining(list[i],w.model.days):
				state = "%d days" % house.remaining(list[i],w.model.days)
			w.text_at(156,y,65,state,12,color)
		else:
			w.text_at(40,y,186,label,13,color)
	w.draw_line(Vector2(238,68),Vector2(238,298),Color("ba9458"))
	if tab == 1:
		preload("res://job_guide.gd").draw(w,house,u,list[row])
		return
	var lines: Array = []
	if tab == 4:
		var key: String = list[row]
		lines = ["House level %d    •    %d EXP" % [house.level,house.experience],
			"%d House Points" % house.points, key+"    /    Rank %d" % house.ranks[key], house.benefit(key),
			"Maximum rank" if house.ranks[key] == 99 else "J   Invest %d %s" % [house.cost(key),"point" if house.cost(key) == 1 else "points"],
			house.next_goal(key),
			"%d territories   •   %d schools   •   +%d coins per day" % [house.territories.size(),house.schools(),house.daily_income()],
			"Ren   /   %s     •     Treasury    %d coins" % [house.rank_title(),house.funds]]
	else:
		lines = ["%s   /   %s   •   Lv %d" % [u.title,u.job,u.level],
			"HP %d     EXP %d / 100" % [u.max_hp(),u.experience],
			"STR %d    AGI %d    DEX %d    INT %d" % [u.strength,u.agility,u.dexterity,u.intelligence],
			"ATK %d    DEF %d    Speed %d" % [u.attack(),u.defense(),u.speed()],
			"Accuracy %d    Evasion %d    Move %d" % [u.accuracy(),u.evasion(),u.movement()]]
		var item: String = list[row] if tab == 2 else u.equipment
		var wear := item.begins_with("Wear / ")
		var accessory := item.get_slice(" / ",1) if wear else ""
		if wear:
			item = u.equipment
		var sword := item.get_slice(" / ",1) if item.contains(" / ") else ""
		var skill: String = u.sword_skill(sword) if sword != "" else Member.KITS[u.job][item]
		lines.append("%s   /   %s   %d AP" % [item,skill,u.progress.get(skill,0)])
		var secondary := "None" if u.secondary == "" else u.secondary
		lines.append("Secondary  %s     •     Passive  %s" % [secondary,"None" if u.passive == "" else u.passive])
		if tab == 2:
			if wear:
				lines[5] = "Wearing   /   "+("None" if u.accessory == "" else u.accessory)
				if accessory == "None":
					lines[6] = "Visit a town outfitter to buy accessories"
					lines.append("J   Remove accessory")
				else:
					Member.Goods.icon(w,accessory,Vector2(272,245),2)
					lines[6] = "%s     •     %s     •     Spare %d" % [accessory,Member.Goods.benefit(accessory),house.spare(accessory)]
					lines.append("Equipped" if u.accessory == accessory else ("J   Equip" if house.spare(accessory) > 0 else "All copies in use"))
			elif sword != "":
				var weapon: Member.Weapon = Member.SWORDS[sword]
				lines[4] = ""
				var art := weapon.art
				w.draw_texture_rect(art.sprite,Rect2(Vector2(258,179),art.sprite.get_size()*2),false)
				w.draw_texture_rect(art.sheath,Rect2(Vector2(389,189),art.sheath.get_size()*2),false)
				w.text_at(474,202,119,"+%d ATK  +%d DEF" % [weapon.attack_bonus,weapon.defense_bonus],12,w.GOLD)
				lines.append("J   Equip     •     Master at 100 AP")
			elif item == "Crow cloak":
				lines.append("J   Equip    •    Double Sword   %d / %d AP" % [u.progress.get(Member.DOUBLE,0),Member.DOUBLE_COST])
			else:
				lines.append("J   Equip     •     Master at 100 AP")
		elif tab == 3:
			if row == 2 and Member.DOUBLE not in u.mastered:
				lines.append("Shinobi   /   Crow cloak   •   %d / %d AP" % [u.progress.get(Member.DOUBLE,0),Member.DOUBLE_COST])
			elif row == 2 and u.job not in Member.SWORD_JOBS:
				lines.append("Requires a sword job in the Ashigaru or Scout line")
			else:
				lines.append("J   Set passive" if row in [1,2] else "J   Set secondary technique")
		else:
			var days := house.remaining(u,w.model.days)
			lines.append("Ready" if days == 0 else "Returns %s   /   %d days" % [w.model.calendar(days),days])
	if tab != 4 and house.away(u):
		lines[7] = "Away   /   "+house.dispatch+"   •   %d / %d" % [house.completed,House.ERRANDS[house.dispatch][1]]
	if tab != 4:
		w.portraits.draw_face(w,u,Vector2(252,69),80,false,house.remaining(u,w.model.days)>0)
	for i in lines.size():
		var header := i < 3 and tab != 4
		w.text_at(336 if header else 244,87+i*28,270 if header else 364,lines[i],14 if i == 0 else 12,w.GOLD if i in [0,7] else w.PAPER)
	var hint := "Q E   Tab    A D   Retainer    W S   Select    J   Set    Shift   Orders    K   Close"
	if tab == 0 and house.can_dismiss(index):
		hint = "Q E   Tab    W S   Retainer    J   Jobs    X   Dismiss    Shift   Orders    K   Close"
	w.text_at(20,326,600,hint,12)
	if dismissing:
		w.draw_rect(Rect2(0,0,640,360),Color("101622a0"))
		w.panel(Rect2(105,110,430,140))
		w.portraits.draw_face(w,u,Vector2(125,140),80)
		w.text_at(214,148,305,"Dismiss %s   /   Lv %d %s?" % [u.title,u.level,u.job],15,w.GOLD)
		w.text_at(214,174,305,"This retainer will leave permanently.",13)
		w.text_at(214,193,305,"Accessories return to the house.",12)
		w.text_at(214,225,305,"J   Dismiss          K   Keep",14,w.GOLD)
