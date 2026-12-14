extends RefCounted

const Battle = preload("res://battle.gd")
const Retainer = preload("res://retainer.gd")
var tile := PackedVector2Array([Vector2(-32,0), Vector2(0,-16), Vector2(32,0), Vector2(0,16)])
var game: Battle
var sprite := Retainer.new()
var cursor: Vector2i
var choice := 0
var delay := 0.0
var retreat := false
var cells: Array[Vector2i]

func _init(model: Battle) -> void:
	game = model
	reset()

func reset() -> void:
	cursor = game.active.pos
	choice = 0
	delay = 0.6
	cells = game.reachable()

func update(delta: float) -> void:
	if game.result == "" and game.active.enemy:
		delay -= delta
		if delay <= 0:
			game.enemy_turn()
			reset()

func aim() -> void:
	cursor = game.active.pos
	for f in game.units:
		if game.valid(game.actions()[choice],f):
			cursor = f.pos
			return

func handle(event: InputEvent) -> bool:
	var ok := event.is_action_pressed("accept_trip")
	var back := event.is_action_pressed("back")
	if game.result != "":
		if ok or back:
			game.house.decide(ok)
			return true
		return false
	if game.active.enemy:
		return false
	if retreat:
		if ok:
			game.finish("Withdrawn")
		if ok or back:
			retreat = false
		return false
	if back:
		if game.moved:
			game.undo()
			reset()
		else:
			retreat = true
		return false
	var directions := {"north":Vector2i.UP,"south":Vector2i.DOWN,"west":Vector2i.LEFT,"east":Vector2i.RIGHT}
	for key in directions:
		if event.is_action_pressed(key) and Battle.BOARD.has_point(cursor+directions[key]):
			cursor += directions[key]
	if game.moved:
		for key in ["pan_north","pan_south"]:
			if event.is_action_pressed(key):
				choice = posmod(choice + (1 if key == "pan_south" else -1),game.actions().size())
				aim()
	if ok:
		if not game.moved:
			if game.move(cursor):
				aim()
			else:
				game.message = "Choose a highlighted tile."
		elif game.act(game.actions()[choice],game.at(cursor)):
			reset()
		else:
			game.message = "Choose a highlighted target or switch actions."
	return false

func screen(cell: Vector2i) -> Vector2:
	return Vector2(288 + (cell.x-cell.y)*32,74 + (cell.x+cell.y)*16)

func draw(w: Node2D) -> void:
	w.draw_set_transform(Vector2.ZERO)
	w.draw_rect(Rect2(0,0,640,360),Color("162d31db"))
	var a := game.active
	var skill: String = game.actions()[choice]
	for y in Battle.BOARD.size.y:
		for x in Battle.BOARD.size.x:
			var cell := Vector2i(x,y)
			var color := Color("ad9969") if (x+y)%2 == 0 else Color("baa877")
			if not a.enemy:
				if not game.moved and cell in cells:
					color = Color("6da693")
				elif game.moved and game.valid(skill,game.at(cell)):
					color = Color("d78459")
			w.draw_set_transform(screen(cell)+Vector2.DOWN*6)
			w.draw_colored_polygon(tile,Color("624d37"))
			w.draw_set_transform(screen(cell))
			w.draw_colored_polygon(tile,color)
			var border: Color = w.GOLD if cell == cursor else Color("554733")
			for i in 4:
				w.draw_line(tile[i],tile[(i+1)%4],border,3 if cell == cursor else 1)
	for depth in 13:
		for f in game.units:
			if f.pos.x+f.pos.y != depth:
				continue
			var p := screen(f.pos)
			var tint := Color("ff8475") if f.enemy else Color("9bdfff")
			if f.hp == 0:
				w.draw_set_transform(Vector2.ZERO)
				w.text_at(p.x-16,p.y+4,32,"KO",12,w.INK)
				continue
			sprite.facing = 5 if f.enemy else 1
			sprite.draw(w,p,w.elapsed,tint)
			w.draw_set_transform(Vector2.ZERO)
			w.draw_rect(Rect2(p.x-14,p.y+3,28,5),w.INK)
			w.draw_rect(Rect2(p.x-13,p.y+4,26.0*f.hp/f.member.max_hp(),3),tint)
			if f == a:
				w.draw_circle(p+Vector2(-15,0),4,w.GOLD)
	w.draw_set_transform(Vector2.ZERO)
	w.panel(Rect2(8,6,624,34))
	w.text_at(10,28,300,"%s  /  %s   %d HP" % [a.member.title,a.member.job,a.hp],13,w.GOLD)
	var target := game.at(cursor)
	if target != null:
		w.text_at(310,28,320,"%s   Lv %d   %d / %d HP" % [target.member.title,target.member.level,target.hp,target.member.max_hp()],13)
	w.panel(Rect2(8,292,624,62))
	w.text_at(10,315,620,game.message,13,w.GOLD)
	var hint := "WASD   Move      J   Commit position      K   Withdraw"
	if game.moved:
		hint = "Q E   ‹ %s ›     WASD   Aim     J   Act     K   Undo" % skill
	if a.enemy:
		hint = "Rival turn"
	if retreat:
		hint = "Leave battle?     J   Withdraw     K   Resume"
	w.text_at(10,338,620,hint,13)
	if game.result != "":
		w.panel(Rect2(92,82,456,186))
		w.text_at(92,118,456,game.result,21,w.GOLD)
		var recruit := game.house.candidate
		var reward := "No victory rewards"
		if game.result == "Victory":
			reward = "50 base House EXP    •    30 base AP    •    +1 House Point"
		w.text_at(92,149,456,reward,12)
		if recruit != null:
			w.text_at(92,177,456,"%s   /   Lv %d %s wants to join" % [recruit.title,recruit.level,recruit.job],14,w.GOLD)
			w.text_at(92,202,456,"STR %d    AGI %d    DEX %d    INT %d" % [recruit.strength,recruit.agility,recruit.dexterity,recruit.intelligence],12)
			w.text_at(92,241,456,"J   Accept      K   Refuse")
		else:
			w.text_at(92,234,456,"J   Return to map")
