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

const Quick = preload("res://quicksave.gd")
const PATH := "user://opening-check.bf"
var w := preload("res://world.tscn").instantiate()

func _initialize() -> void:
	run.call_deferred()

func cycle() -> void:
	assert(Quick.save(w,PATH) == "Quicksaved")
	assert(Quick.load_slot(w,PATH) == "Quickloaded")

func key(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	w._unhandled_input(e)

func dialogue() -> void:
	for i in 20:
		if not w.opening.speaking:
			break
		key("accept_trip")

func run() -> void:
	root.add_child(w)
	w.set_process(false)
	w.house.rng.seed = 123
	for i in w.house.roster.size():
		var member: House.Member = w.house.roster[i]
		w.house.roster[i] = House.Member.new(member.title,member.job,w.house.rng)
	key("campaign")
	w.advance_tick(0.2)
	cycle()
	assert(w.opening.speaking and w.opening.age == 0.2)
	dialogue()
	cycle()
	assert(w.field.game.terrain.interior and not w.field.can_withdraw)
	assert(fight() == "Victory")
	cycle()
	assert(w.opening.scene == w.opening.Scene.DUEL)
	dialogue()
	assert(fight() == "Defeat")
	cycle()
	assert(w.opening.scene == w.opening.Scene.HIRE)
	dialogue()
	assert(w.field == null and w.deployment == null)
	assert(w.house.roster[0].job == "Ashigaru" and w.house.roster[0].experience == 0)
	assert(w.house.points == 0 and w.house.injured.is_empty() and w.house.funds == 100)
	assert("Joined house" in w.house.events)
	w.house.contract = "Northern school"
	key("challenge")
	cycle()
	assert(w.orders.opened and w.orders.row == 0)
	key("accept_trip")
	w._process(1.0)
	assert(w.model.cursor == 11 and w.model.days == 0 and w.model.current == 0)
	assert(w.scroll_y == w.target_y)
	key("challenge")
	key("south")
	key("accept_trip")
	w._process(1.0)
	assert(w.model.cursor == 0 and w.model.days == 0)
	w.house.contract = ""
	key("pub")
	assert(w.pub.opened)
	for i in w.pub.entries(w.house).find("Borrowed crest"):
		key("south")
	key("accept_trip")
	key("accept_trip")
	key("back")
	assert(w.house.contract == "Borrowed crest")
	key("challenge")
	key("accept_trip")
	key("accept_trip")
	w._process(9.0)
	assert(w.model.current == 4 and w.model.days == 2)
	key("accept_trip")
	assert(w.deployment.limit == 4)
	key("ledger")
	assert(w.field.mode == "Briefing")
	key("accept_trip")
	key("ledger")
	cycle()
	assert(fight() == "Victory")
	assert(w.field.mode == "Results" and "Stolen seal" in w.house.events)
	w._process(2.0)
	key("accept_trip")
	assert(w.field.mode == "Epilogue")
	key("accept_trip")
	assert(w.field == null and w.model.current == 4 and w.house.funds == 205)
	assert(w.house.ranks.Espionage == 2 and w.house.contract == "")
	DirAccess.remove_absolute(PATH)
	print("Opening tests passed")
	w.queue_free()
	await create_timer(0.35).timeout
	quit()

func fight() -> String:
	field = w.field
	var g := field.game
	var plan := []
	for step in 600:
		if w.opening.speaking:
			break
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
				var destination := field.cursor
				for cell in field.cells:
					for f in g.units:
						if f.enemy and f.hp > 0 and g.distance(cell,f.pos) < best:
							best = g.distance(cell,f.pos)
							destination = cell
				for i in absi(field.cursor.x-destination.x):
					press("east" if destination.x > field.cursor.x else "west")
				for i in absi(field.cursor.y-destination.y):
					press("south" if destination.y > field.cursor.y else "north")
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
	return g.result
