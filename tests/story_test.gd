extends SceneTree

const Quick = preload("res://quicksave.gd")
const PATH := "user://story-check.bf"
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
	w.house.level = 20
	w.house.ranks.Diplomacy = 3
	w.house.ranks.Warfare = 3
	assert(w.house.rank_title() == "Retainer" and not w.house.offered("North wind"))
	w.house.ranks.Espionage = 2
	assert(not w.house.offered("Ships at dawn"))
	for title in Quick.House.CHAPTERS:
		var job: Dictionary = Quick.House.JOBS[title]
		var chapter: Dictionary = Quick.House.CHAPTERS[title]
		assert(w.house.offered(title))
		w.house.contract = title
		w.model.current = job.site
		w.model.cursor = job.site
		key("accept_trip")
		key("ledger")
		cycle()
		assert(w.field.mode == "Briefing")
		key("accept_trip")
		assert(w.field.mode == "Formation")
		key("ledger")
		var game: Quick.Battle = w.field.game
		assert(game.leader().member.title == chapter.leader)
		assert(game.leader().member.level == job.level)
		assert(game.units.back().member.job == chapter.team.back())
		game.units.back().hp = 0
		game.finish_action()
		assert(game.result == "")
		game.leader().hp = 0
		game.finish_action()
		assert(game.result == "Victory" and game.units[game.team.size()+1].hp > 0)
		if job.event == "Captain":
			assert(game.house_points >= 4 and game.units.size() == 12)
		assert(job.event in w.house.events and not w.house.offered(title))
		w.field.show_results()
		w.field.timer = 2.0
		key("back")
		cycle()
		assert(w.field.mode == "Epilogue")
		key("accept_trip")
		assert(w.field == null)
	assert(w.house.rank_title() == "Captain" and w.house.offered("North wind"))
	assert(not w.house.offered("Cold water"))
	w.house.ranks.Medicine = 3
	for order in ["North wind","Cold water"]:
		assert(w.house.offered(order))
		w.house.contract = order
		var patrol := Quick.Battle.new(w.house,w.house.roster,0,w.house.objective(),Quick.Battle.Setup.NORMAL,order)
		assert(patrol.units.size() == 12 and patrol.leader() == null)
		for fighter in patrol.units:
			assert(not patrol.terrain.water(fighter.pos))
			assert(patrol.at(fighter.pos) == fighter)
		patrol.finish("Victory")
		assert(not w.house.offered(order))
	var hero: Quick.House.Member = w.house.roster[0]
	assert(hero.missing("Gunner",w.house.events) != "")
	hero.mastered = {"A":"Samurai","B":"Sniper","C":"Shinobi"}
	assert(hero.missing("Spymaster",w.house.events) == "" and hero.missing("Gunner",w.house.events) == "")
	DirAccess.remove_absolute(PATH)
	print("Story checks passed")
	w.queue_free()
	await create_timer(0.35).timeout
	quit()
