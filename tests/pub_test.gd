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
	key("pub")
	key("west")
	key("accept_trip")
	assert(w.pub.pick == 1)
	key("accept_trip")
	cycle()
	assert(w.pub.confirming and w.pub.pick == 1)
	key("accept_trip")
	var h: Quick.House = w.house
	assert(h.dispatch == "Mountain herbs" and h.away(h.roster[1]))
	assert(h.roster[1] not in Quick.Deployment.new(h,5,6).team)
	key("back")
	h.advance_dispatch("travel days",2)
	cycle()
	h = w.house
	assert(h.completed == 2 and h.away_index == 1)
	h.advance_dispatch("travel days",1)
	assert(h.ranks.Medicine == 2 and h.dispatch == "" and h.report != "")
	assert(not h.send("Cipher hunt",0,5))
	assert(h.send("Cipher hunt",2,5))
	b = Quick.Battle.new(h,[h.roster[0],h.roster[1]],5,0)
	b.units.back().hp = 0
	b.finish("Victory")
	assert(h.completed == 1)
	h.recall()
	assert(h.ranks.Espionage == 1 and h.send("Drill instructor",1,5))
	for i in 2:
		Quick.Battle.new(h,[h.roster[0]],5,0).finish("Victory")
	assert(h.ranks.Training == 2 and h.dispatch == "")
	assert(not h.offered("The first school"))
	h.ranks.Training = 3
	assert(h.offered("The first school"))
	h.contract = "The first school"
	Quick.Battle.new(h,[h.roster[0]],5,0,Quick.Battle.Setup.NORMAL,h.contract).finish("Victory")
	cycle()
	h = w.house
	assert(h.schools() == 1 and h.daily_income() == 13 and not h.offered("The first school"))
	assert(not h.roster[0].missing("Kensei",h.events).is_empty())
	h.roster[0].mastered = {"A":"Samurai","B":"Warrior Monk"}
	assert(h.roster[0].missing("Kensei",h.events) == "")
	for skill in h.SKILLS:
		assert(h.benefit(skill) != "" and h.next_goal(skill) != "")
	assert(h.send("Mountain herbs",3,5))
	assert(not h.dismiss(0) and not h.dismiss(3))
	h.stock["Crane cord"] = 1
	assert(h.equip_accessory(h.roster[1],"Crane cord"))
	h.injured[h.roster[1]] = 5
	key("ledger")
	key("south")
	key("dismiss")
	cycle()
	assert(w.roster.dismissing)
	key("back")
	assert(w.house.roster.size() == 6)
	key("dismiss")
	key("accept_trip")
	assert(w.house.roster.size() == 5 and w.house.spare("Crane cord") == 1)
	assert(w.house.away_index == 2 and w.house.roster[2].title == "Aya")
	assert(w.house.injured.is_empty())
	key("back")
	w.house.recall()
	while w.house.roster.size() > 1:
		assert(w.house.dismiss(1))
	key("pub")
	key("west")
	key("accept_trip")
	assert(w.pub.pick == -1)
	DirAccess.remove_absolute(PATH)
	print("Pub checks passed")
	w.queue_free()
	await create_timer(0.35).timeout
	quit()
