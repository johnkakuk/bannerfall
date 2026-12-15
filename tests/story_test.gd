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
		assert(job.event in w.house.events and not w.house.offered(title))
		w.field.show_results()
		w.field.timer = 2.0
		key("back")
		cycle()
		assert(w.field.mode == "Epilogue")
		key("accept_trip")
		assert(w.field == null)
	var hero: Quick.House.Member = w.house.roster[0]
	assert(hero.missing("Gunner",w.house.events) != "")
	hero.mastered = {"A":"Samurai","B":"Sniper","C":"Shinobi"}
	assert(hero.missing("Spymaster",w.house.events) == "" and hero.missing("Gunner",w.house.events) == "")
	DirAccess.remove_absolute(PATH)
	print("Story checks passed")
	w.queue_free()
	await create_timer(0.35).timeout
	quit()
