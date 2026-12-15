extends RefCounted

const Battle = preload("res://battle.gd")
const Motion = preload("res://attack_motion.gd")
var attack_style := Motion.Style.OTHER
const View = preload("res://combat_view.gd")
const DIRECTIONS := {"north":Vector2i.UP,"south":Vector2i.DOWN,"west":Vector2i.LEFT,"east":Vector2i.RIGHT}
const MENUS := ["Command","Action","Techniques","Items"]
var can_withdraw := true
var game: Battle
var view: View
var mode := "Command"
var cursor: Vector2i
var choice := 0
var skill := ""
var target: Battle.Fighter
var target_facing: Vector2i
var reviving := false
var previous_hp := 0
var timer := 0.0
var announcement := 1.5
var route: Array[Vector2i] = []
var before_move := Vector2i.RIGHT
var pending_facing := Vector2i.RIGHT
var formation_pick: Battle.Fighter
var repeat_key := ""
var repeat_delay := 0.0
var feedback := ""
var leveled := false
var recap := -1
var recap_age := 0.0
var first_result := {}
var second_delay := 0.0

func pose_time() -> float:
	if mode == "Strike":
		return timer
	return Motion.contact(attack_style)+timer+(0.0 if first_result.is_empty() else second_delay)

func contact_sound() -> void:
	if game.missed:
		sound.emit("move")
	elif game.active.member.healing(skill) > 0:
		sound.emit("remedy")
	elif Motion.is_sword(attack_style):
		sound.emit("clash")
	else:
		sound.emit("body")

var cells: Array[Vector2i] = []
signal sound(id: String)
signal map_return

func show_results() -> void:
	mode = "Results"
	timer = 0.0
	map_return.emit()

func _init(model: Battle, initialize := true) -> void:
	game = model
	view = View.new(game.region)
	if not initialize:
		return
	reset()
	view.focus = view.project(cursor)

func reset() -> void:
	target = null
	feedback = ""
	route.clear()
	cells = game.reachable()
	cursor = game.active.pos
	menu()
	if game.active.enemy:
		mode = "Rival"
		timer = 0.0

func menu() -> void:
	cursor = game.active.pos
	mode = "Command"
	choice = 0
	if game.moved:
		choice = 1
	if game.moved and game.acted:
		face()

func face() -> void:
	mode = "Facing"
	cursor = game.active.pos
	pending_facing = game.active.facing

func options() -> Array:
	match mode:
		"Command": return ["Move","Action","Wait","Status"]
		"Action": return ["Attack","Techniques","Items"] if not game.supplies().is_empty() else ["Attack","Techniques"]
		"Items": return game.supplies()
		"Techniques": return game.actions().slice(1,-1)
	return []

func enabled(label: String) -> bool:
	return not ((label == "Move" and game.moved) or (label == "Action" and game.acted))

func aim(name: String) -> void:
	mode = "Target"
	skill = name
	cursor = game.active.pos
	for f in game.units:
		if game.valid(skill,f):
			cursor = f.pos
			return
	feedback = "No valid target in range"

func walk(dest: Vector2i) -> void:
	route = game.path_to(dest)
	if route.is_empty():
		feedback = "Choose a blue tile"
		return
	before_move = game.active.facing
	game.move(dest)
	mode = "Walking"
	timer = 0.0
	cursor = dest

func windup() -> void:
	var u := game.active.member
	first_result.clear()
	second_delay = 0.0
	attack_style = Motion.style(u.job,skill,u.dual())
	mode = "Strike"
	timer = 0.0
	cursor = target.pos
	target_facing = target.facing
	previous_hp = target.hp
	reviving = previous_hp == 0
	if cursor != game.active.pos:
		game.active.facing = Battle.toward(cursor-game.active.pos)

func next() -> void:
	game.end_turn()
	reset()

func update(delta: float) -> void:
	if mode == "Results" and recap >= 0:
		recap_age += delta
	if mode == "Status" and repeat_key != "" and Input.is_action_pressed(repeat_key):
		repeat_delay -= delta
		while repeat_delay <= 0:
			var dest: Vector2i = cursor + DIRECTIONS[repeat_key]
			if Battle.BOARD.has_point(dest):
				cursor = dest
			repeat_delay += 0.065
	else:
		repeat_key = ""
	var previous := timer
	timer += delta
	announcement = maxf(0.0,announcement-delta)
	view.track(self,delta)
	match mode:
		"Rival":
			if timer >= 0.55:
				walk(game.enemy_destination())
		"Walking":
			var step := mini(floori(timer/View.STEP),route.size()-1)
			if step > floori(previous/View.STEP):
				sound.emit("step_a" if step%2 else "step_b")
			if timer < (route.size()-1)*View.STEP:
				return
			if route.size() > 1:
				game.active.facing = route.back()-route[-2]
			if game.active.enemy:
				var plan := game.best_action()
				if plan[0] == "Wait":
					next()
				else:
					skill = plan[0]
					target = plan[1]
					windup()
			else:
				menu()
		"Strike":
			var swing := Motion.swing_cue(attack_style)
			if Motion.is_sword(attack_style) and previous < swing and timer >= swing:
				sound.emit("swing")
			if attack_style == Motion.Style.BOW and previous < Motion.RELEASE and timer >= Motion.RELEASE:
				sound.emit("release")
			if timer >= Motion.contact(attack_style):
				var level := game.active.member.level
				game.begin_action(skill,target)
				if game.follow_up != null:
					second_delay = View.Dual.interval(game.active.member.job)
				leveled = level < game.active.member.level
				contact_sound()
				timer = 0.0
				mode = "Impact"
		"Impact":
			if game.follow_up != null:
				if previous < second_delay-0.09 and timer >= second_delay-0.09:
					sound.emit("swing")
				if timer >= second_delay:
					first_result = {"amount":game.impact_amount,"miss":game.missed,"crit":game.critical}
					target_facing = target.facing
					previous_hp = target.hp
					var level := game.active.member.level
					game.complete_pair()
					leveled = level < game.active.member.level
					contact_sound()
					timer -= second_delay
				return
			var hold := 0.9 if game.active.enemy else 1.35
			if game.critical:
				hold = 1.45
			if timer >= maxf(hold,Motion.recovery(attack_style)):
				if game.result in ["Victory","Defeat"]:
					mode = "Outcome"
					timer = 0.0
					if game.result == "Victory":
						sound.emit("victory")
				elif game.result != "":
					show_results()
				elif game.active.enemy:
					next()
				else:
					menu()

		"Outcome":
			if timer >= View.OUTCOME_DURATION:
				show_results()

func cancel() -> void:
	match mode:
		"Command":
			if game.moved and not game.move_committed:
				game.undo()
				game.active.facing = before_move
				menu()
			elif can_withdraw:
				mode = "Withdraw"
		"Withdraw","Move","Status","Action": menu()
		"Orient": mode = "Formation"
		"Formation":
			if formation_pick != null:
				formation_pick = null
			else:
				menu()
		"Items":
			mode = "Action"
			choice = 2
		"Techniques":
			mode = "Action"
			choice = 1
		"Target":
			mode = "Action" if skill == "Attack" else ("Items" if skill in Battle.Member.Goods.SUPPLIES else "Techniques")
			choice = options().find(skill)
			cursor = game.active.pos
		"Forecast": mode = "Target"
		"Facing":
			if game.moved and game.acted:
				if not game.move_committed:
					game.undo()
					game.active.facing = before_move
					menu()
				else:
					feedback = "Choose a direction and press J"
			else:
				menu()

func formation() -> void:
	if cursor.x > 1:
		feedback = "Place allies in the blue zone"
		return
	var other := game.at(cursor)
	if formation_pick == null:
		formation_pick = other
		return
	pending_facing = formation_pick.facing
	mode = "Orient"

func commit_formation() -> void:
	var other := game.at(cursor)
	if other != null:
		other.pos = formation_pick.pos
	formation_pick.facing = pending_facing
	mode = "Formation"
	formation_pick.pos = cursor
	formation_pick = null
	game.origin = game.active.pos
	cells = game.reachable()

func confirm() -> void:
	match mode:
		"Command":
			match options()[choice]:
				"Wait": face()
				"Move","Action","Status":
					mode = options()[choice]
					choice = 0
		"Action":
			if choice == 0:
				aim("Attack")
			else:
				mode = options()[choice]
				choice = 0
		"Techniques","Items": aim(options()[choice])
		"Move": walk(cursor)
		"Target":
			target = game.at(cursor)
			if game.valid(skill,target):
				mode = "Forecast"
				choice = 0
			else:
				feedback = "Choose a highlighted unit"
		"Forecast":
			if choice == 0:
				windup()
			else:
				cancel()
		"Facing":
			game.active.facing = pending_facing
			next()
		"Formation": formation()
		"Orient": commit_formation()
		"Status": menu()
		"Withdraw":
			game.finish("Withdrawn")
			show_results()

func handle(event: InputEvent) -> bool:
	if not event.is_pressed() or event.is_echo() or mode in ["Walking","Strike","Impact","Rival"]:
		return false
	var ok := event.is_action_pressed("accept_trip")
	var back := event.is_action_pressed("back")
	if mode == "Briefing":
		if ok:
			mode = "Formation"
			sound.emit("confirm")
		return false
	if mode == "Epilogue":
		return ok
	if mode == "Outcome":
		if ok and timer > 0.5:
			timer = maxf(timer,View.OUTCOME_DURATION-0.4)
		return false
	if mode == "Results":
		if game.result in ["Victory","Defeat"] and timer < 1.1:
			if ok or back:
				timer = 1.1
			return false
		if event.is_action_pressed("pan_north") or event.is_action_pressed("pan_south"):
			var count := game.team.size()+int(game.house.candidate != null)
			var delta := 1 if event.is_action_pressed("pan_south") else -1
			recap = posmod(recap+1+delta,count+1)-1
			recap_age = 0.0
			sound.emit("move")
			return false
		if recap >= 0:
			if ok or back:
				recap = -1
				sound.emit("cancel")
			return false
		if ok or back:
			game.house.decide(ok)
			if game.leader() and game.result == "Victory":
				mode = "Epilogue"
				timer = 0.0
				return false
			return true
		return false
	if event.is_action_pressed("turbo"):
		return false
	announcement = 0.0
	feedback = ""
	if back:
		cancel()
		sound.emit("cancel")
	elif ok:
		confirm()
		sound.emit("confirm")
	elif event.is_action_pressed("ledger"):
		if mode == "Formation" and formation_pick == null:
			reset()
			announcement = 1.5
	elif mode == "Forecast":
		if event.is_action_pressed("north") or event.is_action_pressed("south"):
			choice = 1-choice
			sound.emit("move")
	elif mode in MENUS:
		var direction := int(event.is_action_pressed("south"))-int(event.is_action_pressed("north"))
		if direction:
			var list := options()
			choice = posmod(choice+direction,list.size())
			while not enabled(list[choice]):
				choice = posmod(choice+direction,list.size())
			sound.emit("move")
	else:
		for key in DIRECTIONS:
			if not event.is_action_pressed(key):
				continue
			if mode in ["Facing","Orient"]:
				pending_facing = DIRECTIONS[key]
			elif mode in ["Move","Target","Status","Formation"]:
				if mode == "Status":
					repeat_key = key
					repeat_delay = 0.22
				var dest: Vector2i = cursor + DIRECTIONS[key]
				if Battle.BOARD.has_point(dest):
					cursor = dest
			sound.emit("move")
		if mode in ["Status","Target","Formation"]:
			for key in ["pan_north","pan_south"]:
				if event.is_action_pressed(key):
					var index := game.units.find(game.at(cursor))
					for i in game.units.size():
						index = posmod(index+(1 if key == "pan_south" else -1),game.units.size())
						var unit := game.units[index]
						if mode == "Target" and not game.valid(skill,unit):
							continue
						if mode == "Formation" and unit.enemy:
							continue
						cursor = unit.pos
						break
	return false

func draw(w: Node2D) -> void:
	view.draw(w,self)
