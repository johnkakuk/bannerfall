extends SceneTree

const Battlefield = preload("res://battlefield.gd")
var world := preload("res://world.tscn").instantiate()

func _initialize() -> void:
	run.call_deferred()

func turbo(held: bool) -> void:
	var event := InputEventAction.new()
	event.action = "turbo"
	event.pressed = held
	world._input(event)

func run() -> void:
	root.add_child(world)
	world.set_process(false)
	var step: float = world.STEP_SECONDS
	world._process(step*0.5)
	assert(world.ticks == 0)
	world._process(step*0.5)
	assert(world.ticks == 1)
	turbo(true)
	assert(Engine.time_scale == 4.0 and AudioServer.playback_speed_scale == 4.0)
	turbo(false)
	assert(Engine.time_scale == 1.0 and AudioServer.playback_speed_scale == 1.0)
	world.start_battle(world.deployment.team)
	var field: Battlefield = world.field
	field.mode = "Status"
	field.cursor = Vector2i(0,1)
	field.repeat_key = "east"
	field.repeat_delay = 0.22
	Input.action_press("east")
	turbo(true)
	# Four 60 Hz display frames at turbo pass 16 simulation ticks.
	for i in 4:
		world._process(step*Engine.time_scale)
	assert(world.ticks == 17 and field.cursor == Vector2i(1,1))
	assert(is_equal_approx(field.timer,step*16))
	Input.action_release("east")
	world.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert(Engine.time_scale == 1.0 and AudioServer.playback_speed_scale == 1.0)
	world.field = null
	world.deployment = null
	world.model.cursor = 3
	world.start_departure()
	world.rival.spawn(27,0)
	turbo(true)
	for i in 9:
		world._process(step*Engine.time_scale)
	assert(world.departure == null and world.progress > 0)
	assert(world.rival.parties[0].presence == 1.0)
	turbo(false)
	world._process(1.0)
	assert(world.model.current == 3 and world.model.days == 1)
	world.music.stop()
	world.sound.stop()
	await create_timer(0.25).timeout
	turbo(true)
	world.free()
	assert(Engine.time_scale == 1.0 and AudioServer.playback_speed_scale == 1.0)
	print("Clock tests passed")
	quit()
