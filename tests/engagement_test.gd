extends SceneTree

const House = preload("res://house.gd")
const Field = preload("res://battlefield.gd")
const Battle = preload("res://battle.gd")
var field: Field

func press(action: String) -> bool:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return field.handle(event)

func _init() -> void:
	for action in preload("res://world.gd").BINDINGS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	var h := House.new()
	h.rng.seed = 123
	for i in h.roster.size():
		var u := h.roster[i]
		h.roster[i] = Battle.Member.new(u.title,u.job,h.rng)
	var g := Battle.new(h,h.roster,0,0)
	field = Field.new(g)
	assert(g.active == g.units[0])
	# Drive the command menu to a complete victory, including rival responses.
	var plan := []
	for step in 600:
		match field.mode:
			"Command":
				if not g.moved:
					press("accept_trip")
				else:
					plan = g.best_action()
					if plan[0] == "Wait":
						press("south")
					press("accept_trip")
			"Move":
				var best := 1000
				for cell in field.cells:
					for f in g.units:
						if f.enemy and f.hp > 0 and g.distance(cell,f.pos) < best:
							best = g.distance(cell,f.pos)
							field.cursor = cell
				press("accept_trip")
			"Action":
				if plan[0] != "Attack":
					press("south")
				press("accept_trip")
			"Target":
				for i in g.units.size():
					if field.cursor == plan[1].pos:
						break
					press("pan_south")
				press("accept_trip")
			"Techniques","Forecast","Facing":
				press("accept_trip")
			"Results":
				break
			_:
				field.update(2)
	print("Level 1 engagement: ", g.result, " after ", g.turns, " turns")
	assert(g.result == "Victory" and h.points == 1 and g.turns > 6)
	assert(field.mode == "Results" and g.house_xp == 50 and g.house_points == 1)
	assert(g.earned_ap.size() == 6 and g.earned_exp.size() == 6)
	assert(not press("accept_trip"))
	assert(press("accept_trip"))
	# An attack before moving permits repositioning without a second attack.
	var duel := Battle.new(h,[h.roster[0]],0,0)
	duel.units[1].pos = Vector2i(2,3)
	duel.units[1].hp = 500
	field = Field.new(duel)
	press("south")
	for i in 4:
		press("accept_trip")
	field.update(0.6)
	field.update(1.5)
	assert(duel.acted and not duel.moved and not duel.valid("Attack",duel.units[1]))
	press("accept_trip")
	press("south")
	press("accept_trip")
	field.update(1)
	assert(field.mode == "Facing")
	press("back")
	assert(not duel.moved and duel.acted)
	print("Engagement tests passed")
	quit()
