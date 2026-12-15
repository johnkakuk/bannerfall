extends SceneTree

const Quick = preload("res://quicksave.gd")
const PATH := "user://rest-check.bf"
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
	w.house.injured[w.house.roster[2]] = 0
	assert(w.house.send("Mountain herbs",1,0))
	key("pub")
	key("west")
	key("west")
	key("south")
	key("accept_trip")
	cycle()
	key("accept_trip")
	assert(w.nights == 3 and not w.pub.opened)
	w._process(1.4)
	cycle()
	assert(w.nights == 2 and w.model.days == 1)
	w._process(1.6)
	assert(w.house.funds == 130 and w.model.days == 3)
	assert(w.house.remaining(w.house.roster[2],3) == 4 and w.house.away_index == -1)
	w.rival.spawn(1,3)
	w.rest(7)
	w.rival.parties[0].goal = 0
	w._process(0.5)
	cycle()
	w._process(0.5)
	assert(w.rival.engaged and w.model.days == 4 and w.house.funds == 125)
	assert(w.nights == 0 and w.rival.timer > 0)
	DirAccess.remove_absolute(PATH)
	print("Inn checks passed")
	w.queue_free()
	await create_timer(0.35).timeout
	quit()
