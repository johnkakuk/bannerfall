extends SceneTree

const Quick = preload("res://quicksave.gd")
const PATH := "user://company-check.bf"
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
	w.house.level = 12
	for i in 3:
		var roles: Array = w.house.company_jobs(i,5)
		assert(roles[0] in ["Samurai","Shinobi","Sniper"])
		w.house.events.append(w.house.Member.MILESTONES[w.house.CAPTAINS[i]])
		assert(w.house.company_jobs(i,5)[0] == w.house.CAPTAINS[i])
	w.house.ranks.Espionage = 4
	w.rival.spawn(0,0)
	w.rival.opponent = w.rival.parties[0]
	var index: int = w.rival.opponent.company
	cycle()
	w._process(4.0)
	assert(w.deployment.team.size() == 6 and w.rival.opponent.company == index)
	key("ledger")
	cycle()
	var g: Quick.Battle = w.field.game
	var roster: Array = w.house.company_jobs(index,5)
	for i in roster.size():
		assert(g.units[6+i].member.job == roster[i] and g.units[6+i].member.level == 12)
		assert(not g.units[6+i].member.dual())
	DirAccess.remove_absolute(PATH)
	print("Company checks passed")
	w.queue_free()
	await create_timer(0.35).timeout
	quit()
