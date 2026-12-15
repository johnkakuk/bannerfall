extends SceneTree

const Quick = preload("res://quicksave.gd")
const PATH := "user://test-roundtrip.bf"
var w := preload("res://world.tscn").instantiate()

func _initialize() -> void:
	run.call_deferred()

func save() -> void:
	assert(Quick.save(w,PATH) == "Quicksaved")

func restore() -> void:
	assert(Quick.load_slot(w,PATH) == "Quickloaded")

func run() -> void:
	root.add_child(w)
	w.set_process(false)
	w.deployment.index = 2
	w.house.injured[w.house.roster[5]] = 0
	save()
	w.deployment = null
	restore()
	assert(w.deployment.index == 2 and w.deployment.team[0] == w.house.roster[0])
	assert(w.house.injured.has(w.house.roster[5]))
	w.deployment = null
	var legacy := Quick.snapshot(w)
	legacy.version = 1
	legacy.erase("shop")
	legacy.house.erase("stock")
	for row in legacy.members:
		row.erase("accessory")
	var payload := var_to_bytes(legacy)
	var old_slot := FileAccess.open(PATH,FileAccess.WRITE)
	old_slot.store_buffer(Quick.digest(payload))
	old_slot.store_buffer(payload)
	old_slot.close()
	restore()
	assert(w.house.stock.is_empty() and not w.shop.opened)
	w.model.cursor = w.model.current
	var event := InputEventAction.new()
	event.pressed = true
	event.action = "accept_trip"
	for i in 3:
		w._unhandled_input(event)
	assert(w.house.equip_accessory(w.house.roster[1],"Crane cord"))
	w._unhandled_input(event)
	save()
	w._unhandled_input(event)
	assert(w.house.funds == 10)
	restore()
	assert(w.shop.confirming and w.house.funds == 55 and w.house.spare("Crane cord") == 0)
	assert(w.house.roster[1].accessory == "Crane cord")
	event.action = "back"
	w._unhandled_input(event)
	assert(w.house.equip_accessory(w.house.roster[1],""))
	w.roster.tab = 2
	w.roster.row = w.roster.options().size()-1
	event.action = "east"
	w._unhandled_input(event)
	event.action = "accept_trip"
	w._unhandled_input(event)
	w._unhandled_input(event)
	assert(w.house.stock["Crane cord"] == 0 and w.roster.row < w.roster.options().size())
	event.action = "back"
	w._unhandled_input(event)
	assert(not w.shop.opened)
	w.model.cursor = 3
	w.rival.spawn(27,0)
	w.start_departure()
	w._process(0.15)
	save()
	w._process(0.45)
	var pos: Vector2 = w.hero
	restore()
	assert(w.departure != null and w.rival.parties.size() == 1)
	w._process(0.45)
	assert(w.hero == pos and w.progress > 0)
	save()
	w._process(1.0)
	var day: int = w.model.days
	restore()
	w._process(1.0)
	assert(w.model.days == day and day == 1)
	var u: Quick.House.Member = w.house.roster[0]
	u.mastered[u.DOUBLE] = "Shinobi"
	u.select_passive(u.DOUBLE)
	u.dexterity = 20
	w.start_battle([u])
	w.field.formation_pick = w.field.game.units[0]
	save()
	restore()
	assert(w.field.formation_pick == w.field.game.active)
	w.field.formation_pick = null
	w.house.rng.seed = 140
	var victim: Quick.Battle.Fighter = w.field.game.units[1]
	victim.pos = Vector2i(2,3)
	victim.member.strength = 22
	victim.hp = victim.member.max_hp()
	w.field.target = victim
	w.field.skill = "Attack"
	w.field.windup()
	w.field.update(0.39)
	assert(w.field.game.follow_up == victim)
	save()
	w.field.update(w.field.second_delay+0.01)
	var hp := victim.hp
	var state: int = w.house.rng.state
	restore()
	assert(w.field.target == w.field.game.follow_up)
	assert(w.field.game.active.member == w.house.roster[0])
	w.field.update(w.field.second_delay+0.01)
	assert(w.field.target.hp == hp and w.house.rng.state == state)
	assert(w.field.game.earned_exp[w.house.roster[0]] == 20)
	w.field.game.finish("Victory")
	w.field.show_results()
	w.house.candidate = w.house.recruit(1)
	save()
	restore()
	assert(w.field.mode == "Results" and w.house.candidate != null)
	assert(w.field.game.lesson_gains.has(w.house.roster[0]))
	w.field.timer = 2
	event.action = "pan_north"
	w._unhandled_input(event)
	assert(w.field.recap == w.field.game.team.size())
	save()
	restore()
	event.action = "back"
	w._unhandled_input(event)
	assert(w.field.recap == -1 and w.house.candidate != null)
	event.action = "pan_south"
	w._unhandled_input(event)
	w.field.update(0.25)
	save()
	restore()
	assert(w.field.recap == 0 and w.field.recap_age == 0.25)
	check_remedy()
	var file := FileAccess.open(PATH,FileAccess.WRITE)
	file.store_string("truncated")
	file.close()
	assert(Quick.load_slot(w,PATH) == "Damaged save" and w.field.mode == "Impact")
	DirAccess.remove_absolute(PATH)
	w.music.stop()
	w.sound.stop()
	await create_timer(0.3).timeout
	w.free()
	print("Quicksave tests passed")
	quit()

func check_remedy() -> void:
	var medic: Quick.House.Member = w.house.roster[3]
	medic.equip("Silk roll")
	w.start_battle([medic,w.house.roster[1]])
	w.field.target = w.field.game.units[1]
	w.field.target.hp = 0
	w.field.skill = "Revive"
	w.field.windup()
	w.field.update(0.60)
	assert(w.field.reviving and w.field.target.hp == 0)
	save()
	w.field.update(0.21)
	var healed: int = w.field.target.hp
	assert(healed > 0)
	restore()
	assert(w.field.mode == "Strike" and w.field.target.hp == 0)
	w.field.update(0.21)
	assert(w.field.mode == "Impact" and w.field.target.hp == healed)
