extends SceneTree

var world := preload("res://world.tscn").instantiate()

func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	world._unhandled_input(event)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	root.add_child(world)
	await process_frame
	press(KEY_ENTER)
	assert(world.roster.opened)
	for key in [KEY_E, KEY_S, KEY_J, KEY_E, KEY_S, KEY_J, KEY_E, KEY_E]:
		press(key)
		await process_frame
	assert(world.house.roster[0].job == "Archer")
	assert(world.house.roster[0].equipment == "Hawk crest")
	press(KEY_K)
	assert(not world.roster.opened)
	print("Play tests passed")
	quit()
