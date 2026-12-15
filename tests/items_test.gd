extends SceneTree

const Quick = preload("res://quicksave.gd")
const PATH := "user://item-check.bf"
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
	key("accept_trip")
	key("north")
	key("accept_trip")
	key("accept_trip")
	key("back")
	assert(w.house.funds == 35 and w.house.stock["Smelling salts"] == 1)
	assert(not w.house.equip_accessory(w.house.roster[1],"Smelling salts"))
	w.start_battle(w.house.roster.slice(0,3))
	key("ledger")
	var game: Quick.Battle = w.field.game
	assert(not game.valid("Smelling salts",game.units[1]))
	game.units[1].hp = 0
	assert(game.valid("Smelling salts",game.units[1]))
	key("south")
	key("accept_trip")
	key("south")
	key("south")
	key("accept_trip")
	assert(w.field.mode == "Items")
	key("accept_trip")
	key("accept_trip")
	key("back")
	key("back")
	assert(w.field.mode == "Items" and w.house.stock["Smelling salts"] == 1)
	for i in 3:
		key("accept_trip")
	w.field.update(0.58)
	cycle()
	assert(w.field.mode == "Strike" and w.house.stock["Smelling salts"] == 1)
	w.field.update(0.25)
	cycle()
	game = w.field.game
	assert(game.units[1].hp == 18 and game.supplies().is_empty())
	assert(w.house.stock["Smelling salts"] == 0)
	game.finish("Victory")
	assert(w.house.injured.is_empty())
	assert(w.house.trade("Herb wrap",false))
	game = Quick.Battle.new(w.house,w.house.roster.slice(0,2),0,0)
	game.active.hp -= 6
	assert(game.resolve("Herb wrap",game.active))
	assert(game.active.hp == game.active.member.max_hp() and w.house.stock["Herb wrap"] == 0)
	DirAccess.remove_absolute(PATH)
	print("Item checks passed")
	w.queue_free()
	await create_timer(0.35).timeout
	quit()
