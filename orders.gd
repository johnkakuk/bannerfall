extends RefCounted

const Travel = preload("res://travel.gd")
const House = preload("res://house.gd")
const COMMANDS := ["Objective","Nearest town","Retainers","Pub","Outfitter","Rival patrols"]
var opened := false
var row := 0

func enter() -> void:
	opened = true
	row = 0

func nearest(map: Travel) -> int:
	var best := -1
	var roads := Travel.POINTS.size()
	for i in Travel.TYPES.size():
		if Travel.TYPES[i] != "town":
			continue
		var distance := map.route(map.current,i).size()
		if distance < roads:
			best = i
			roads = distance
	return best

func available(w: Node, i: int) -> bool:
	match COMMANDS[i]:
		"Objective": return w.house.contract != ""
		"Pub","Outfitter": return Travel.TYPES[w.model.current] == "town"
	return true

func handle(w: Node, event: InputEvent) -> void:
	if event.is_action_pressed("north") or event.is_action_pressed("south"):
		row = posmod(row+(1 if event.is_action_pressed("south") else -1),COMMANDS.size())
		w.cue("move")
	elif event.is_action_pressed("challenge") or event.is_action_pressed("back"):
		opened = false
		w.cue("cancel")
	elif event.is_action_pressed("accept_trip"):
		if not available(w,row):
			w.cue("cancel")
			return
		opened = false
		w.cue("confirm")
		match COMMANDS[row]:
			"Objective","Nearest town":
				var index: int = w.house.objective() if row == 0 else nearest(w.model)
				w.model.cursor = index
				w.caret = w.model.caret_anchor(index)
				w.center_on(Travel.POINTS[index].y)
			"Retainers": w.roster.opened = true
			"Pub": w.pub.enter(w.house)
			"Outfitter": w.shop.enter()
			"Rival patrols": w.rival.challenge(w.model,w.house.territories)

func draw(w: Node2D) -> void:
	var h: House = w.house
	var map: Travel = w.model
	w.draw_rect(Rect2(0,0,640,360),Color("10162699"))
	w.panel(Rect2(21,18,598,324))
	w.text_at(35,48,180,"House orders",19,w.GOLD)
	w.text_at(238,48,354,"%s   •   %s   •   %d coins" % [map.location_name(map.current),map.calendar(),h.funds],14)
	w.draw_line(Vector2(38,62),Vector2(602,62),Color("ba9458"))
	w.draw_line(Vector2(216,76),Vector2(216,284),Color("ba9458"))
	for i in COMMANDS.size():
		var y := 99+i*33
		if i == row:
			w.draw_rect(Rect2(37,y-20,164,28),Color("395451"))
			w.draw_rect(Rect2(37,y-20,3,28),w.GOLD)
		var color: Color = (w.GOLD if i == row else w.PAPER) if available(w,i) else Color("8b9c9b")
		w.text_at(37,y,164,COMMANDS[i],14,color)
	var ready := 0
	for u in h.roster:
		if not h.away(u) and h.remaining(u,map.days) == 0:
			ready += 1
	var ongoing := h.contract if h.contract != "" else "Visit a town pub for work"
	w.text_at(224,92,378,"Commission",13,w.GOLD)
	w.text_at(224,116,378,ongoing,16)
	w.text_at(224,144,378,"Dispatch",13,w.GOLD)
	var dispatch := "No retainer away"
	if h.away_index >= 0:
		var task: Array = House.ERRANDS[h.dispatch]
		dispatch = "%s   /   %s    •    %d / %d %s" % [h.roster[h.away_index].title,h.dispatch,h.completed,task[1],task[0]]
	w.text_at(224,166,378,dispatch,13)
	w.text_at(224,195,378,"%s   •   Lv %d   •   %d / %d ready   •   +%d daily" % [h.rank_title(),h.level,ready,h.roster.size(),h.daily_income()],13,w.GOLD)
	w.draw_line(Vector2(240,211),Vector2(589,211),Color("ba9458"))
	var detail := ""
	var tip := ""
	match COMMANDS[row]:
		"Objective","Nearest town":
			var dest := h.objective() if row == 0 else nearest(map)
			if dest < 0:
				detail = "No active commission"
				tip = "Choose Nearest town to locate a pub."
			else:
				var days := map.route(map.current,dest).size()
				detail = "%s    /    %d %s    •    %s" % [Travel.NAMES[dest],days,"day" if days == 1 else "days",map.calendar(days)]
				tip = "J   Center the map without traveling"
		"Retainers":
			detail = "Retainers, jobs, equipment and House Points"
			tip = "Q / E   Browse tabs in the ledger"
		"Pub","Outfitter":
			detail = "Missions, rumors, dispatches and rest" if row == 3 else "Buy and sell accessories and supplies"
			tip = "Available here" if available(w,row) else "Visit the nearest town"
		"Rival patrols":
			detail = "%d patrols on the map" % w.rival.parties.size()
			tip = "J   Call out rivals" if w.rival.parties.is_empty() else "J   Disperse current patrols"
	w.text_at(224,241,378,detail,14,w.GOLD)
	w.text_at(224,268,378,tip,13)
	w.draw_line(Vector2(38,293),Vector2(602,293),Color("ba9458"))
	w.text_at(21,322,598,"W S   Select      J   Confirm      K   Close      F5   Save      F9   Load",12)
