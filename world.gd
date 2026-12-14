extends Node2D

const Travel = preload("res://travel.gd")
const WALK_PIXELS_PER_SECOND := 137.5
const STOP_SECONDS := 0.3
const LAND = preload("res://art/japan.png")
const Retainer = preload("res://retainer.gd")
const TOWN = preload("res://art/kyoto.png")
const TERRAIN = preload("res://art/terrain.png")
const FRAMES = {"forest":0, "mountain":1, "plains":2, "river":3, "blank":4}
const VIEW_HEIGHT := 360
const PAN_SPEED := 390.0
const BINDINGS = {"north":KEY_W, "south":KEY_S, "west":KEY_A, "east":KEY_D, "accept_trip":KEY_J, "back":KEY_K, "pan_north":KEY_Q, "pan_south":KEY_E, "turbo":KEY_SPACE}
const CARET_SPEED := 222.5
const INK = Color("162e32")
const GOLD = Color("ffdc79")
const PAPER = Color("fff6d8")
var model := Travel.new()
var retainer := Retainer.new()
var caret := model.caret_anchor(model.current)
var departure: Tween
var impact := 0.0
var elapsed := 0.0
var progress := 0.0
var stop_remaining := 0.0
var hero: Vector2 = Travel.POINTS[0]
var music := AudioStreamPlayer.new()
var sound := AudioStreamPlayer.new()

var scroll_y := 0.0
var target_y := 0.0
var previous_mouse_mode: Input.MouseMode

func center_on(y: float) -> void:
	target_y = clampf(y - 130.0, 0.0, LAND.get_height() - VIEW_HEIGHT)

func _ready() -> void:
	previous_mouse_mode = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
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
	Engine.time_scale = 1.0
	Input.mouse_mode = previous_mouse_mode
	music.stop()
	sound.stop()
	# Godot releases stopped streams on subsequent audio mixes. At shutdown
	# there are no more scene frames to give the mixer that time.
	OS.delay_msec(80)

func cue(id: String) -> void:
	sound.stream = load("res://audio/%s.wav" % id)
	sound.play()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		Engine.time_scale = 1.0

func _input(event: InputEvent) -> void:
	# Turbo remains available during departure and travel, when navigation is locked.
	if event.is_action_pressed("turbo"):
		Engine.time_scale = 4.0
	elif event.is_action_released("turbo"):
		Engine.time_scale = 1.0

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse or departure != null or not model.remaining.is_empty():
		return
	if event.is_action_pressed("back"):
		model.cursor = model.current
		caret = model.caret_anchor(model.current)
		center_on(hero.y)
		cue("cancel")
	elif event.is_action_pressed("accept_trip") and model.cursor >= 0 and model.cursor != model.current:
		start_departure()

func start_departure() -> void:
	var anchor := model.caret_anchor(model.cursor)
	var strike := anchor + Vector2.DOWN * 8
	departure = create_tween()
	departure.tween_property(self, "caret", anchor + Vector2.UP * 21, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	departure.tween_property(self, "caret", strike, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	departure.tween_callback(cue.bind("confirm"))
	departure.tween_property(self, "impact", 1.0, 0.12)
	departure.tween_callback(begin_trip)

func begin_trip() -> void:
	impact = 0.0
	departure = null
	model.depart()
	center_on(hero.y)
	scroll_y = target_y

func move_caret(delta: float) -> void:
	var direction := Input.get_vector("west", "east", "north", "south")
	var pan := Input.get_axis("pan_north", "pan_south")
	var old_target := target_y
	target_y = clampf(target_y + pan * PAN_SPEED * delta, 0.0, LAND.get_height() - VIEW_HEIGHT)
	caret.y += target_y - old_target
	caret += direction * CARET_SPEED * delta
	caret = caret.clamp(Vector2(10, 40), Vector2(LAND.get_width() - 18, LAND.get_height() - 8))

	var nearest := model.nearby_location(caret)
	if nearest >= 0 and pan == 0.0:
		var offset := model.caret_anchor(nearest) - caret
		if direction == Vector2.ZERO:
			caret += offset * (1.0 - exp(-14.0 * delta))
		elif offset.dot(direction) > 0.0:
			# Only steer sideways on approach. Never brake or pull back on departure.
			caret += offset.slide(direction) * (1.0 - exp(-3.0 * delta))
	if nearest != model.cursor:
		model.cursor = nearest
		if nearest >= 0:
			cue("move")

	# Keep the blade below the date and leave room for location labels while browsing.
	target_y = clampf(target_y, caret.y - (VIEW_HEIGHT - 40.0), caret.y - 82.0)
	target_y = clampf(target_y, 0.0, LAND.get_height() - VIEW_HEIGHT)

func _process(delta: float) -> void:
	elapsed += delta
	if stop_remaining > 0.0:
		stop_remaining = maxf(0.0, stop_remaining - delta)
	elif not model.remaining.is_empty():
		var next: int = model.remaining.front()
		var length := model.road(model.current, next).get_baked_length()
		var previous := progress
		progress = minf(1.0, progress + delta * WALK_PIXELS_PER_SECOND / length)
		var span := 8.0 / length
		var behind := model.road_position(model.current, next, maxf(0.0, progress - span))
		var ahead := model.road_position(model.current, next, minf(1.0, progress + span))
		retainer.walk(ahead - behind, (progress - previous) * length)
		hero = model.road_position(model.current, next, progress).round()
		if progress >= 1.0:
			progress = 0.0
			retainer.distance = 0.0
			model.arrive()
			if model.remaining.is_empty():
				caret = model.caret_anchor(model.current)
				cue("arrival")
			else:
				stop_remaining = STOP_SECONDS
	if not model.remaining.is_empty():
		center_on(hero.y)
	elif departure == null:
		move_caret(delta)
	scroll_y = move_toward(scroll_y, target_y, delta * 760.0)
	queue_redraw()

func panel(rect: Rect2) -> void:
	draw_rect(rect, INK)
	draw_rect(rect.grow(-2), Color("ba9458"), false, 1)

func text_at(x: float, y: float, width: float, value: String, size := 13, color := PAPER) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x,y), value, HORIZONTAL_ALIGNMENT_CENTER, width, size, color)

func draw_dashes(curve: Curve2D, color: Color) -> void:
	for distance in range(0, int(curve.get_baked_length()), 12):
		draw_line(curve.sample_baked(distance), curve.sample_baked(distance + 7), color, 3)

# Local origin is the point of the cursor, in viewport pixels.
func draw_tanto(tip: Vector2) -> void:
	draw_set_transform(tip)
	var red := Color("b13930")
	draw_colored_polygon(PackedVector2Array([Vector2(2,-31), Vector2(12,-29), Vector2(16,-23),
		Vector2(10,-25), Vector2(9,-20), Vector2(5,-27), Vector2(2,-28)]), INK)
	draw_colored_polygon(PackedVector2Array([Vector2(3,-30), Vector2(11,-28), Vector2(13,-25),
		Vector2(9,-27), Vector2(8,-24), Vector2(6,-28), Vector2(3,-29)]), red)
	draw_rect(Rect2(-4,-33,8,14), INK)
	draw_rect(Rect2(-3,-32,6,2), GOLD)
	for y in [-29,-26,-23]:
		draw_rect(Rect2(-3,y,6,2), red)
		draw_rect(Rect2(-1,y,2,2), GOLD)
	draw_rect(Rect2(-8,-21,16,5), INK)
	draw_rect(Rect2(-7,-20,14,2), GOLD)
	draw_colored_polygon(PackedVector2Array([Vector2(-4,-17), Vector2(4,-17),
		Vector2(4,-8), Vector2(0,1), Vector2(-4,-5)]), INK)
	draw_colored_polygon(PackedVector2Array([Vector2(-2,-16), Vector2(2,-16),
		Vector2(2,-8), Vector2(0,-2), Vector2(-2,-6)]), Color("99cbd5"))
	draw_rect(Rect2(-2,-16,2,11), Color.WHITE)
	draw_rect(Rect2(-3,-17,6,2), GOLD)

func _draw() -> void:
	draw_set_transform(Vector2(0, -roundf(scroll_y)))
	draw_texture(LAND, Vector2.ZERO)
	for region in [[448, 244, "E Z O"], [115, 421, "S E A   O F   J A P A N"], [475, 1110, "P A C I F I C"], [380, 1280, "K Y U S H U"]]:
		text_at(region[0]-100, region[1], 200, region[2], 11, Color("436b6caf"))
	var route := model.route(model.current, model.cursor) if model.cursor >= 0 else []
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
	var scroll := Vector2(0, roundf(scroll_y))
	retainer.draw(self, hero - scroll, elapsed)
	draw_set_transform(-scroll)
	var tip := model.caret_anchor(model.cursor) if traveling else caret
	if departure == null:
		tip.y -= sin(elapsed * 4) * 2
	elif impact > 0.0:
		draw_arc(tip, 4 + impact * 17, 0, TAU, 24, Color(GOLD, 1.0 - impact), 2)
	draw_tanto(tip.round() - scroll)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(630,47,4,250),Color("162e3277"))
	var scale_y := 250.0 / LAND.get_height()
	draw_rect(Rect2(630,47 + scroll_y * scale_y,4,VIEW_HEIGHT * scale_y),PAPER)
	var date_label := "SUMMER   /   " + model.calendar()
	var width := ceilf(ThemeDB.fallback_font.get_string_size(date_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x) + 24
	panel(Rect2(10,10,width,32))
	text_at(10,31,width,date_label,13,GOLD)
