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
	world.model.cursor = 4
	press(KEY_SHIFT)
	assert(world.rival.site >= 0)
	world.begin_trip()
	world._process(3.0)
	assert(world.rival.engaged and world.model.days == 1 and world.model.remaining.is_empty())
	world._process(0.8)
	await process_frame
	world.house.injured[world.house.roster[0]] = 1
	press(KEY_J)
	await process_frame
	assert(world.deployment.team.size() == 5)
	press(KEY_J)
	assert(world.deployment.team.size() == 5)
	press(KEY_S)
	press(KEY_J)
	assert(world.deployment.team.size() == 4)
	press(KEY_ENTER)
	await process_frame
	assert(world.field != null)
	for i in 10:
		if not world.field.game.active.enemy:
			break
		world._process(1.0)
	press(KEY_J)
	press(KEY_Q)
	assert(world.field.game.moved)
	await process_frame
	press(KEY_K)
	press(KEY_K)
	press(KEY_J)
	await process_frame
	assert(world.field.game.result == "Withdrawn")
	press(KEY_J)
	assert(world.field == null)
	assert(not world.rival.engaged)
	# Give the last arrival cue a mixer frame before tearing down the scene.
	await create_timer(0.35).timeout
	world.queue_free()
	await process_frame
	print("Play tests passed")
	quit()
