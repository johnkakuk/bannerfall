extends SceneTree

const Quick = preload("res://quicksave.gd")
const PATH := "user://pub-check.bf"
var w := preload("res://world.tscn").instantiate()

func _initialize() -> void:
	run.call_deferred()

func key(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	w._unhandled_input(event)

func cycle() -> void:
	assert(Quick.save(w,PATH) == "Quicksaved")
	assert(Quick.load_slot(w,PATH) == "Quickloaded")

func run() -> void:
	root.add_child(w)
	w.set_process(false)
	key("back")
	key("pub")
	assert(w.pub.opened and not w.house.offered("Salt and silk"))
	key("accept_trip")
	cycle()
	assert(w.pub.confirming)
	key("accept_trip")
	assert(w.house.objective() == 2)
	key("accept_trip")
	key("accept_trip")
	assert(w.house.objective() == -1)
	key("accept_trip")
	key("accept_trip")
	key("back")
	w.model.cursor = 2
	key("accept_trip")
	for i in 600:
		w.advance_tick(1.0/60.0)
		if w.model.current == 2:
			break
	assert(w.model.current == 2)
	var patrol := Quick.Battle.new(w.house,w.house.roster.slice(0,2),1,2)
	patrol.finish("Victory")
	assert(w.house.objective() == 2)
	w.house.level = 10
	key("accept_trip")
	cycle()
	assert(w.deployment.commission == "Shrine escort" and w.deployment.limit == 4)
	key("ledger")
	cycle()
	var b: Quick.Battle = w.field.game
	assert(b.commission == "Shrine escort" and b.units.back().member.level == 1)
	b.finish("Defeat")
	assert(w.house.contract == "Shrine escort")
	b = Quick.Battle.new(w.house,w.house.roster.slice(0,4),1,2,Quick.Battle.Setup.NORMAL,w.house.contract)
	b.finish("Victory")
	b.finish("Victory")
	assert(b.coins == 135 and w.house.objective() == -1)
	assert(w.house.ranks.Diplomacy == 2 and w.house.offered("Salt and silk"))
	w.house.contract = "Harima watch"
	b = Quick.Battle.new(w.house,w.house.roster.slice(0,4),1,17,Quick.Battle.Setup.NORMAL,w.house.contract)
	b.finish("Victory")
	cycle()
	assert(w.house.territories == [17] and not w.house.offered("Harima watch"))
	assert(w.house.daily_income() == 4 and w.house.offered("Aki stockade"))
	w.field = null
	w.deployment = null
	var funds: int = w.house.funds
	w.model.days = 4
	w.model.cursor = 0
	key("accept_trip")
	for i in 600:
		w.advance_tick(1.0/60.0)
		if w.model.current == 0:
			break
	assert(w.house.funds == funds+4 and w.rival.parties.size() == 1)
	assert(w.rival.parties[0].site not in [0,17])
	DirAccess.remove_absolute(PATH)
	print("Pub checks passed")
	w.queue_free()
	await create_timer(0.35).timeout
	quit()
