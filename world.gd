extends Node2D

const Travel = preload("res://travel.gd")
const WALK_PIXELS_PER_SECOND := 110.0
const STOP_SECONDS := 0.3
const LAND = preload("res://art/summer.png")
const HERO = preload("res://art/samurai.png")
const ICONS = [preload("res://art/kyoto.png"), preload("res://art/osaka.png"), preload("res://art/nara.png"), preload("res://art/otsu.png"), preload("res://art/iga.png")]
const BINDINGS = {"north":KEY_W, "south":KEY_S, "west":KEY_A, "east":KEY_D, "accept_trip":KEY_J, "back":KEY_K}
const DIRS = {"north":Vector2.UP, "south":Vector2.DOWN, "west":Vector2.LEFT, "east":Vector2.RIGHT}
const INK = Color("162e32")
const GOLD = Color("ffdc79")
const PAPER = Color("fff6d8")
var model := Travel.new()
var asking := false
var elapsed := 0.0
var progress := 0.0
var stop_remaining := 0.0
var hero: Vector2 = Travel.POINTS[0]
var music := AudioStreamPlayer.new()
var sound := AudioStreamPlayer.new()

func _ready() -> void:
	for action in BINDINGS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var binding := InputEventKey.new()
			binding.keycode = BINDINGS[action]
			InputMap.action_add_event(action, binding)
	add_child(sound)
	add_child(music)
	music.volume_db = -8
	var custom := "res://audio/overworld.ogg"
	music.stream = load(custom) if ResourceLoader.exists(custom) else preload("res://audio/summer.wav")
	music.finished.connect(music.play.bind(0.0))
	music.play()

func _exit_tree() -> void:
	music.stop()
	sound.stop()
	# Godot releases stopped streams on subsequent audio mixes. At shutdown
	# there are no more scene frames to give the mixer that time.
	OS.delay_msec(80)

func cue(id: String) -> void:
	sound.stream = load("res://audio/%s.wav" % id)
	sound.play()

func _unhandled_input(event: InputEvent) -> void:
	if not model.remaining.is_empty():
		return
	if event.is_action_pressed("back"):
		if not asking:
			model.cursor = model.current
		asking = false
		cue("cancel")
	elif event.is_action_pressed("accept_trip") and model.cursor != model.current:
		if asking:
			model.depart()
		asking = not asking
		cue("confirm")
	elif not asking:
		for action in DIRS:
			if event.is_action_pressed(action):
				var old := model.cursor
				model.navigate(DIRS[action])
				if old != model.cursor:
					cue("move")
				break

func _process(delta: float) -> void:
	elapsed += delta
	if stop_remaining > 0.0:
		stop_remaining = maxf(0.0, stop_remaining - delta)
	elif not model.remaining.is_empty():
		var next: int = model.remaining.front()
		var length := model.road(model.current, next).get_baked_length()
		progress = minf(1.0, progress + delta * WALK_PIXELS_PER_SECOND / length)
		hero = model.road_position(model.current, next, progress).round()
		if progress >= 1.0:
			progress = 0.0
			model.arrive()
			if model.remaining.is_empty():
				cue("arrival")
			else:
				stop_remaining = STOP_SECONDS
	queue_redraw()

func panel(rect: Rect2) -> void:
	draw_rect(rect, INK)
	draw_rect(rect.grow(-2), Color("ba9458"), false, 1)

func text_at(x: float, y: float, width: float, value: String, size := 13, color := PAPER) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x,y), value, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)

func _draw() -> void:
	draw_texture(LAND, Vector2.ZERO)
	for i in range(15):
		var p := Vector2(12 + i * 31 % 62, 185 + i * 17 % 94)
		p.x += roundf(4 * sin(elapsed * 1.5 + i))
		draw_line(p,p + Vector2(8,0), Color("c6f9ee"), 1)
	var route := model.route(model.current,model.cursor)
	for edge in Travel.ROADS:
		var path := model.road(edge[0], edge[1]).get_baked_points()
		draw_polyline(path, Color("785838"), 6)
		draw_polyline(path, Color("e4bf80"), 4)
	var prev := model.current
	for index in route:
		var curve := model.road(prev, index)
		for distance in range(0, int(curve.get_baked_length()), 12):
			draw_line(curve.sample_baked(distance), curve.sample_baked(distance + 7), Color("fff781"), 3)
		prev = index
	for i in range(ICONS.size()):
		var p: Vector2 = Travel.POINTS[i]
		draw_texture(ICONS[i],p - Vector2(24,39))
		draw_rect(Rect2(p + Vector2(-32,8),Vector2(64,18)),INK)
		text_at(p.x-32,p.y+22,64,Travel.TOWNS[i],12,GOLD if model.cursor==i else PAPER)
	var traveling := not model.remaining.is_empty()
	var walking := traveling and stop_remaining <= 0.0
	var frame := int(elapsed*8) % 4 if walking else 0
	var offset := Vector2(-12,-29)
	if not walking:
		offset.y += roundf(sin(elapsed*3))
	draw_texture_rect_region(HERO,Rect2(hero+offset, Vector2(24,32)),Rect2(frame*24,0,24,32))
	var loc: Vector2 = Travel.POINTS[model.cursor]
	var tip := loc + Vector2(0,-40+roundf(sin(elapsed*4)*3))
	for r in [10,7]:
		draw_colored_polygon(PackedVector2Array([tip+Vector2(-r,-r),tip+Vector2(r,-r),tip+Vector2(0,r-6)]),INK if r==10 else GOLD)
	panel(Rect2(10,10,185,32))
	text_at(10,31,185,"SUMMER   /   "+model.calendar(),13,GOLD)
	panel(Rect2(10,311,620,39))
	var days := route.size()
	var duration := str(days) + (" day" if days==1 else " days")
	text_at(15,336,210,Travel.TOWNS[model.cursor]+"   ·   "+duration,16,GOLD)
	text_at(225,335,395,"On the road…" if traveling else "WASD   Select       J   Travel       K   Back")
	if asking:
		panel(Rect2(180,140,280,80))
		text_at(180,171,280,"Travel to "+Travel.TOWNS[model.cursor]+" in "+duration+"?",17)
		text_at(180,200,280,"J   Depart        K   Cancel",14,GOLD)
