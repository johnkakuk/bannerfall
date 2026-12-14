extends RefCounted

const House = preload("res://house.gd")
var team: Array = []
var index := 0
var limit: int
var house: House
var day: int
var opening: bool

func _init(owner: House, today: int, cap: int, quick_start := false) -> void:
	opening = quick_start
	house = owner
	day = today
	limit = cap
	for u in house.roster:
		if team.size() < limit and house.remaining(u,day) == 0:
			team.append(u)

func handle(event: InputEvent) -> void:
	if event.is_action_pressed("north"):
		index = posmod(index-1,house.roster.size())
	if event.is_action_pressed("south"):
		index = (index+1) % house.roster.size()
	if event.is_action_pressed("accept_trip"):
		var unit := house.roster[index]
		if unit in team:
			team.erase(unit)
		elif team.size() < limit and house.remaining(unit,day) == 0:
			team.append(unit)

func draw(w: Node2D) -> void:
	w.panel(Rect2(65,24,510,312))
	w.text_at(65,56,510,"Choose retainers     •     %d / %d" % [team.size(),limit],18,w.GOLD)
	var start := clampi(index-4,0,maxi(0,house.roster.size()-8))
	for i in range(start,mini(start+8,house.roster.size())):
		var u := house.roster[i]
		var y := 89 + (i-start)*26
		if i == index:
			w.draw_rect(Rect2(84,y-18,472,24),Color("395451"))
		var icon: Texture2D = w.retainer.frames[0] if u == house.roster[0] else w.portraits.pose(u.job)
		var width := roundi(24.0*icon.get_width()/icon.get_height())
		w.draw_texture_rect(icon,Rect2(102-width/2,y-19,width,24),false)
		w.text_at(114,y,96,u.title)
		w.text_at(210,y,140,u.job)
		w.text_at(350,y,60,"Lv %d" % u.level)
		var days := house.remaining(u,day)
		var status := "Selected" if u in team else "Available"
		if days > 0:
			status = "Out %d days" % days
		w.text_at(410,y,140,status,13,w.GOLD if u in team else w.PAPER)
	if opening:
		w.text_at(65,280,510,"3 rivals   •   1 HP each",14,w.GOLD)
	var hint := "Return   Formation" if not team.is_empty() else "Choose a unit"
	w.text_at(65,314,510,"W S   Browse      J   Toggle      %s      K   Back" % hint,12)
