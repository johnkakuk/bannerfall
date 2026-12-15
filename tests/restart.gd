extends SceneTree

var w := preload("res://world.tscn").instantiate()

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	root.add_child(w)
	w.quick_slot = "user://test-campaign-restart.bf"
	var saving := "--write-test" in OS.get_cmdline_user_args()
	if saving:
		w.deployment = null
		w.house.events.append("Joined house")
		w.house.contract = "Borrowed crest"
		w.house.funds = 123456
		w.house.territories.append(17)
		assert(w.house.send("Drill instructor",2,0))
		w.orders.enter()
	var key := InputEventKey.new()
	key.keycode = KEY_F5 if saving else KEY_F9
	key.pressed = true
	Input.parse_input_event(key)
	await process_frame
	await process_frame
	assert(w.notice == ("Quicksaved" if saving else "Quickloaded"))
	assert(w.house.funds == 123456 and w.house.objective() == 4 and w.orders.opened)
	assert(w.house.away(w.house.roster[2]) and w.house.territories == [17])
	assert(w.house.events == ["Joined house"] and w.deployment == null)
	if not saving:
		DirAccess.remove_absolute(w.quick_slot)
	print(w.notice," across process boundary")
	w.queue_free()
	for i in 25:
		await process_frame
	quit()
