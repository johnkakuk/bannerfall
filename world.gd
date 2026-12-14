extends Node2D

const Travel = preload("res://travel.gd")
const WALK_PIXELS_PER_SECOND := 110.0
const STOP_SECONDS := 0.3
const LAND = preload("res://art/japan.png")
const HERO = preload("res://art/samurai.png")
const TOWN = preload("res://art/kyoto.png")
const TERRAIN = preload("res://art/terrain.png")
const FRAMES = {"forest":0, "mountain":1, "plains":2, "river":3, "blank":4}
const VIEW_HEIGHT := 360
const PAN_SPEED := 390.0
const BINDINGS = {"north":KEY_W, "south":KEY_S, "west":KEY_A, "east":KEY_D, "accept_trip":KEY_J, "back":KEY_K, "pan_north":KEY_Q, "pan_south":KEY_E}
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

var scroll_y := 0.0
var target_y := 0.0
var edge_pan := 0.0

func center_on(y: float) -> void:
	edge_pan = 0.0
	target_y = clampf(y - 130.0, 0.0, LAND.get_height() - VIEW_HEIGHT)

func _ready() -> void:
	center_on(hero.y)
	scroll_y = target_y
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
	if not asking and event is InputEventMouseMotion:
		var y: float = event.position.y
		edge_pan = -1.0 if y < 25 else (1.0 if y > VIEW_HEIGHT - 25 else 0.0)
		return
	if not asking and event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var amount := -60.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 60.0
			edge_pan = 0.0
			target_y = clampf(target_y + amount * event.factor, 0.0, LAND.get_height() - VIEW_HEIGHT)
		return
	if event.is_action_pressed("back"):
		if not asking:
			model.cursor = model.current
		center_on(Travel.POINTS[model.cursor].y)
		asking = false
		cue("cancel")
	elif event.is_action_pressed("accept_trip") and model.cursor != model.current:
		if asking:
			model.depart()
			center_on(hero.y)
			scroll_y = target_y
		else:
			center_on(Travel.POINTS[model.cursor].y)
		asking = not asking
		cue("confirm")
	elif not asking:
		for action in DIRS:
			if event.is_action_pressed(action):
				var old := model.cursor
				model.navigate(DIRS[action])
				center_on(Travel.POINTS[model.cursor].y)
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
	if not model.remaining.is_empty():
		center_on(hero.y)
	elif not asking:
		var pan := Input.get_axis("pan_north", "pan_south")
		if pan != 0.0:
			edge_pan = 0.0
		target_y = clampf(target_y + (pan + edge_pan) * PAN_SPEED * delta, 0.0, LAND.get_height() - VIEW_HEIGHT)
	scroll_y = move_toward(scroll_y, target_y, delta * 760.0)
	queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		edge_pan = 0.0

func panel(rect: Rect2) -> void:
	draw_rect(rect, INK)
	draw_rect(rect.grow(-2), Color("ba9458"), false, 1)

func text_at(x: float, y: float, width: float, value: String, size := 13, color := PAPER) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x,y), value, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)

func draw_dashes(curve: Curve2D, color: Color) -> void:
	for distance in range(0, int(curve.get_baked_length()), 12):
		draw_line(curve.sample_baked(distance), curve.sample_baked(distance + 7), color, 3)

func _draw() -> void:
	draw_set_transform(Vector2(0, -roundf(scroll_y)))
	draw_texture(LAND, Vector2.ZERO)
	for region in [[448, 244, "E Z O"], [115, 421, "S E A   O F   J A P A N"], [475, 1110, "P A C I F I C"], [380, 1280, "K Y U S H U"]]:
		text_at(region[0]-100, region[1], 200, region[2], 11, Color("436b6caf"))
	var route := model.route(model.current,model.cursor)
	for edge in Travel.ROADS:
		var road := model.road(edge[0], edge[1])
		var path := road.get_baked_points()
		draw_polyline(path, Color("fff0bf"), 5)
		if Vector2i(edge[0], edge[1]) in Travel.CROSSINGS:
			draw_dashes(road, Color("376676"))
		else:
			draw_polyline(path, Color("a34e37"), 3)
	var prev := model.current
	for index in route:
		draw_dashes(model.road(prev, index), Color("fff781"))
		prev = index
	for i in range(Travel.POINTS.size()):
		var p: Vector2 = Travel.POINTS[i]
		var kind: String = Travel.TYPES[i]
		var anchor := p - Vector2(24,39)
		if kind == "town":
			draw_texture(TOWN, anchor)
		else:
			draw_texture_rect_region(TERRAIN, Rect2(anchor, Vector2(48,48)), Rect2(FRAMES[kind]*48,0,48,48))
		if kind != "blank":
			draw_rect(Rect2(p + Vector2(-34,8),Vector2(68,18)),INK)
			text_at(p.x-34,p.y+22,68,Travel.NAMES[i],12,GOLD if model.cursor==i else PAPER)
	var traveling := not model.remaining.is_empty()
	var walking := traveling and stop_remaining <= 0.0
	var frame := int(elapsed*8) % 4 if walking else 0
	var offset := Vector2(-12,-29)
	if not walking:
		offset.y += roundf(sin(elapsed*3))
	draw_texture_rect_region(HERO,Rect2(hero+offset, Vector2(24,32)),Rect2(frame*24,0,24,32))
	var loc: Vector2 = Travel.POINTS[model.cursor]
	var height := 16 if Travel.TYPES[model.cursor] == "blank" else 40
	var tip := loc + Vector2(0,-height+roundf(sin(elapsed*4)*3))
	for r in [10,7]:
		draw_colored_polygon(PackedVector2Array([tip+Vector2(-r,-r),tip+Vector2(r,-r),tip+Vector2(0,r-6)]),INK if r==10 else GOLD)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(630,47,4,250),Color("162e3277"))
	var scale_y := 250.0 / LAND.get_height()
	draw_rect(Rect2(630,47 + scroll_y * scale_y,4,VIEW_HEIGHT * scale_y),PAPER)
	panel(Rect2(10,10,185,32))
	text_at(10,31,185,"SUMMER   /   "+model.calendar(),13,GOLD)
	panel(Rect2(10,311,620,39))
	var days := route.size()
	var duration := str(days) + (" day" if days==1 else " days")
	text_at(15,336,210,model.location_name(model.cursor)+"   ·   "+duration,14,GOLD)
	text_at(225,335,395,"On the road…" if traveling else "WASD  Select     Q/E  Scroll     J  Travel     K  Back")
	if asking:
		panel(Rect2(140,218,360,80))
		text_at(140,249,360,"Travel to "+model.location_name(model.cursor)+" in "+duration+"?",17)
		text_at(180,278,280,"J   Depart        K   Cancel",14,GOLD)
