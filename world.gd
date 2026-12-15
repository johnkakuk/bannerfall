extends Node2D

const Travel = preload("res://travel.gd")
const WALK_PIXELS_PER_SECOND := 137.5
const STOP_SECONDS := 0.3
const RoadArt = preload("res://road_art.gd")
const ATLAS = preload("res://art/atlas.png")
const LOCATIONS = preload("res://art/locations.png")
const MAP_SIZE := Vector2i(640, 1440)
const Retainer = preload("res://retainer.gd")
# Source bounds on the transparent location sheet, with a small clear margin.
const ICON_REGIONS = {
	"town": Rect2i(28, 78, 484, 416),
	"forest": Rect2i(552, 70, 440, 424),
	"mountain": Rect2i(1024, 120, 488, 374),
	"plains": Rect2i(28, 588, 484, 330),
	"river": Rect2i(538, 578, 462, 342),
	"blank": Rect2i(1204, 687, 118, 120),
}
const VIEW_HEIGHT := 360
const PAN_SPEED := 390.0
const RETURN_SPEED := 900.0
const Quick = preload("res://quicksave.gd")
var quick_slot := Quick.SLOT
var notice := ""
var notice_ticks := 0
const BINDINGS = {"dismiss":KEY_X,"campaign":KEY_C,"outfit":KEY_O,"pub":KEY_P,"quicksave":KEY_F5,"quickload":KEY_F9, "challenge":KEY_SHIFT, "ledger":KEY_ENTER, "north":KEY_W, "south":KEY_S, "west":KEY_A, "east":KEY_D, "accept_trip":KEY_J, "back":KEY_K, "pan_north":KEY_Q, "pan_south":KEY_E, "turbo":KEY_SPACE}
const CARET_SPEED := 222.5
const INK = Color("162e32")
const GOLD = Color("ffdc79")
const PAPER = Color("fff6d8")
var land: Texture2D
var icons: Dictionary = {}
const Battlefield = preload("res://battlefield.gd")
var field: Battlefield
const Deployment = preload("res://deployment.gd")
var deployment: Deployment
var rival := preload("res://rival.gd").new()
var house := preload("res://house.gd").new()
var opening := preload("res://opening.gd").new()
var orders := preload("res://orders.gd").new()
var pub := preload("res://pub.gd").new()
var shop := preload("res://outfitter.gd").new()
var roster := preload("res://roster.gd").new(house)
var model := Travel.new()
var portraits := preload("res://class_art.gd").new()
var retainer := Retainer.new()
var caret := model.caret_anchor(model.current)
# Simulation time is independent of rendering. Engine.time_scale already
# scales the delta Godot supplies to _process, including fractional ticks.
const TICKS_PER_SECOND := 60
const STEP_SECONDS := 1.0 / TICKS_PER_SECOND
const TURBO_SPEED := 4.0
var ticks := 0
var pending_seconds := 0.0

class Departure:
	var age := 0.0
	var start: Vector2
	var scroll: float
	var pan_seconds := 0.0

var departure: Departure
var impact := 0.0
var elapsed: float:
	get: return ticks * STEP_SECONDS
var progress := 0.0
var nights := 0
var night_phase := 0.0
var stop_remaining := 0.0
var hero: Vector2 = Travel.POINTS[0]
var music := AudioStreamPlayer.new()
var sound := AudioStreamPlayer.new()
const EFFECT_DB := {"swing":-3, "release":-4, "clash":-7, "body":-3, "step_a":-7, "step_b":-12, "remedy":-5, "victory":-3}
const FALLBACK_CUES := {"body":"confirm", "clash":"confirm", "remedy":"confirm", "victory":"arrival"}
var effects := {}

var scroll_y := 0.0
var target_y := 0.0
var previous_mouse_mode: Input.MouseMode

func center_on(y: float) -> void:
	target_y = clampf(y - 130.0, 0.0, MAP_SIZE.y - VIEW_HEIGHT)

func prepare_atlas() -> void:
	# Resample once, then draw at integer positions on the same grid as the retainer.
	var background := ATLAS.get_image()
	background.resize(MAP_SIZE.x, MAP_SIZE.y, Image.INTERPOLATE_LANCZOS)
	RoadArt.paint(background, model)
	land = ImageTexture.create_from_image(background)
	var sheet := LOCATIONS.get_image()
	for kind in ICON_REGIONS:
		var icon := sheet.get_region(ICON_REGIONS[kind])
		var width := 22 if kind == "blank" else 60
		var height := roundi(float(icon.get_height()) * width / icon.get_width())
		if kind == "blank":
			# A circular marker lying flat on the map, viewed from 45° above it.
			height = roundi(width * sin(deg_to_rad(45.0)))
		icon.resize(width, height, Image.INTERPOLATE_LANCZOS)
		icons[kind] = ImageTexture.create_from_image(icon)

func _ready() -> void:
	prepare_atlas()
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
	for id in EFFECT_DB:
		var path := "res://audio/local/%s.wav" % id
		if ResourceLoader.exists(path):
			var player := AudioStreamPlayer.new()
			player.stream = load(path)
			player.volume_db = EFFECT_DB[id]
			add_child(player)
			effects[id] = player
	add_child(sound)
	add_child(music)
	music.volume_db = -8
	music.finished.connect(music.play.bind(0.0))
	var setup := Battlefield.Battle.Setup.QUICK_DEFEAT
	var args := OS.get_cmdline_user_args()
	if "--class-test" in args or "--double-sword" in args:
		setup = Battlefield.Battle.Setup.DUEL
		var jobs := ["Scout","Shinobi","Spymaster"]
		for i in jobs.size():
			var slot := i+1 # Slot zero always uses Ren's artwork.
			var member := Battlefield.Battle.Member.new(house.roster[slot].title,jobs[i],house.rng)
			if "--double-sword" in args:
				member.mastered[member.DOUBLE] = "Shinobi"
				member.select_passive(member.DOUBLE)
			house.roster[slot] = member
	deployment = Deployment.new(house,model.days,3,setup)
	if "--campaign" in args and setup != Battlefield.Battle.Setup.DUEL:
		opening.start(self)
	else:
		score(true)

func score(combat: bool) -> void:
	var track := "res://audio/overworld.ogg"
	if combat and ResourceLoader.exists("res://audio/combat.ogg"):
		track = "res://audio/combat.ogg"
	if combat and model.current != 0 and ResourceLoader.exists("res://audio/local/mountain.ogg"):
		track = "res://audio/local/mountain.ogg"
	music.stream = load(track) if ResourceLoader.exists(track) else preload("res://audio/summer.wav")
	music.play()

func start_battle(team: Array, setup := Battlefield.Battle.Setup.NORMAL) -> void:
	var assignment := deployment.commission if deployment else ""
	var company := rival.opponent.company if rival.engaged else -1
	field = Battlefield.new(Battlefield.Battle.new(house,team,model.days,model.current,setup,assignment,company))
	field.can_withdraw = not rival.engaged
	field.sound.connect(cue)
	field.map_return.connect(return_from_battle)
	field.mode = "Briefing" if field.game.leader() else "Formation"
	field.cursor = field.game.units[0].pos
	field.view.focus = field.view.project(field.cursor)
	field.announcement = 0.0

func return_from_battle() -> void:
	if opening.scene != opening.Scene.OFF:
		opening.complete(self)
		return
	deployment = null
	rival.clear()
	score(false)
	caret = model.caret_anchor(model.current)
	model.cursor = model.current
	center_on(hero.y)
	scroll_y = target_y

func _exit_tree() -> void:
	set_speed(1.0)
	Input.mouse_mode = previous_mouse_mode
	music.stop()
	sound.stop()
	for player in effects.values():
		player.stop()
	# Godot releases stopped streams on subsequent audio mixes. At shutdown
	# there are no more scene frames to give the mixer that time.
	OS.delay_msec(80)

func cue(id: String) -> void:
	if id in effects:
		effects[id].play()
		return
	if id in EFFECT_DB:
		if not FALLBACK_CUES.has(id):
			return
		id = FALLBACK_CUES[id]
	sound.stream = load("res://audio/%s.wav" % id)
	sound.play()

func set_speed(multiplier: float) -> void:
	Engine.time_scale = multiplier
	AudioServer.playback_speed_scale = multiplier

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		set_speed(1.0)

func _input(event: InputEvent) -> void:
	# Turbo remains available during departure and travel, when navigation is locked.
	if event.is_action_pressed("turbo"):
		set_speed(TURBO_SPEED)
	elif event.is_action_released("turbo"):
		set_speed(1.0)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quicksave") or event.is_action_pressed("quickload"):
		notice = Quick.save(self,quick_slot) if event.is_action_pressed("quicksave") else Quick.load_slot(self,quick_slot)
		notice_ticks = TICKS_PER_SECOND*2
		queue_redraw()
		return
	if event is InputEventMouse or nights > 0 or departure != null or not model.remaining.is_empty():
		return
	if opening.speaking:
		opening.handle(self,event)
		return
	if field != null:
		if field.mode == "Formation" and field.formation_pick == null and event.is_action_pressed("back"):
			field = null
			return
		if field.handle(event):
			field = null
			cue("arrival")
		return
	if deployment != null:
		if event.is_action_pressed("campaign") and deployment.setup in [Battlefield.Battle.Setup.QUICK_WIN,Battlefield.Battle.Setup.QUICK_DEFEAT]:
			opening.start(self)
		elif event.is_action_pressed("ledger") and not deployment.team.is_empty():
			start_battle(deployment.team,deployment.setup)
			cue("confirm")
		elif event.is_action_pressed("back") and not rival.engaged:
			deployment = null
			score(false)
		else:
			deployment.handle(event)
		return
	if rival.engaged:
		return
	if orders.opened:
		orders.handle(self,event)
		return
	if pub.opened:
		pub.handle(self,event)
		return
	if shop.opened:
		shop.handle(self,event)
		return
	if roster.opened:
		if event.is_action_pressed("challenge") and not roster.dismissing:
			roster.opened = false
			orders.enter()
			cue("confirm")
			return
		roster.handle(event)
		return
	if event.is_action_pressed("challenge") or event.is_action_pressed("back") or event.is_action_pressed("accept_trip"):
		house.report = ""
	if event.is_action_pressed("challenge"):
		if "Joined house" in house.events:
			orders.enter()
		else:
			rival.challenge(model,house.territories)
		cue("confirm")
	elif event.is_action_pressed("ledger"):
		roster.opened = true
		cue("confirm")
	elif event.is_action_pressed("back"):
		model.cursor = model.current
		caret = model.caret_anchor(model.current)
		center_on(hero.y)
		cue("cancel")
	elif event.is_action_pressed("pub") and Travel.TYPES[model.current] == "town":
		pub.enter(house)
		cue("confirm")
	elif event.is_action_pressed("accept_trip") and model.cursor == model.current and house.objective() == model.current:
		var job: Dictionary = house.JOBS[house.contract]
		deployment = Deployment.new(house,model.days,job.cap)
		deployment.commission = house.contract
		score(true)
	elif (event.is_action_pressed("outfit") or event.is_action_pressed("accept_trip")) and model.cursor == model.current and Travel.TYPES[model.current] == "town":
		shop.enter()
		cue("confirm")
	elif event.is_action_pressed("accept_trip") and model.cursor >= 0 and model.cursor != model.current:
		start_departure()

func start_departure() -> void:
	departure = Departure.new()
	departure.start = caret
	departure.scroll = scroll_y
	center_on(hero.y)
	var distance := absf(target_y - scroll_y)
	if distance > 0.0:
		departure.pan_seconds = clampf(distance / RETURN_SPEED, 0.12, 1.2)

func advance_departure(delta: float) -> void:
	var previous := departure.age
	departure.age += delta
	var age := departure.age
	var anchor := model.caret_anchor(model.cursor)
	var raised := anchor + Vector2.UP * 21
	if age < 0.16:
		caret = departure.start.lerp(raised,1.0-pow(1.0-age/0.16,2))
		return
	caret = raised.lerp(anchor+Vector2.DOWN*8,pow(minf(1.0,(age-0.16)/0.08),2))
	if previous < 0.24 and age >= 0.24:
		cue("confirm")
	impact = clampf((age-0.24)/0.12,0,1)
	# Keep both travelers still until the camera finds the starting point.
	if age >= 0.36+departure.pan_seconds:
		scroll_y = target_y
		begin_trip()
	elif age > 0.36:
		var phase := (age-0.36)/departure.pan_seconds
		scroll_y = lerpf(departure.scroll,target_y,0.5-0.5*cos(PI*phase))

func begin_trip() -> void:
	impact = 0.0
	departure = null
	model.depart()
	rival.plan(model)

func rest(count: int) -> void:
	nights = count
	night_phase = 0
	model.cursor = model.current
	caret = model.caret_anchor(model.current)
	center_on(hero.y)
	rival.plan_day(model,model.current)

func settle_day() -> void:
	house.funds += house.daily_income()
	house.advance_dispatch("travel days",1)
	if not house.territories.is_empty() and model.days % 5 == 0:
		rival.reinforce(model,house.territories)
	rival.arrive(model)

func advance_night(delta: float) -> void:
	night_phase = minf(1.0,night_phase+delta/0.95)
	scroll_y = move_toward(scroll_y,target_y,delta*760)
	rival.walk(model,night_phase)
	if night_phase < 1.0:
		return
	night_phase = 0
	nights -= 1
	house.funds -= pub.RATE
	model.days += 1
	settle_day()
	if rival.engaged:
		nights = 0
	elif nights > 0:
		rival.plan_day(model,model.current)
	else:
		cue("arrival")

func move_caret(delta: float) -> void:
	var direction := Input.get_vector("west", "east", "north", "south")
	var pan := Input.get_axis("pan_north", "pan_south")
	var old_target := target_y
	target_y = clampf(target_y + pan * PAN_SPEED * delta, 0.0, MAP_SIZE.y - VIEW_HEIGHT)
	caret.y += target_y - old_target
	caret += direction * CARET_SPEED * delta
	caret = caret.clamp(Vector2(10, 40), Vector2(MAP_SIZE.x - 18, MAP_SIZE.y - 8))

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
	target_y = clampf(target_y, 0.0, MAP_SIZE.y - VIEW_HEIGHT)

func _process(delta: float) -> void:
	pending_seconds += delta
	var count := floori(pending_seconds*TICKS_PER_SECOND+1e-8)
	pending_seconds -= count*STEP_SECONDS
	for i in count:
		ticks += 1
		notice_ticks = maxi(0,notice_ticks-1)
		advance_tick(STEP_SECONDS)
	queue_redraw()

func advance_tick(delta: float) -> void:
	if opening.speaking:
		opening.age += delta
		return
	if field == null and deployment == null:
		rival.update(delta)
	if field != null:
		field.update(delta)
		return
	if deployment != null:
		return
	if departure != null:
		advance_departure(delta)
		return
	if rival.engaged:
		var previous := rival.timer
		rival.timer += delta
		if previous < rival.BURST and rival.timer >= rival.BURST:
			cue("clash")
		if rival.timer >= rival.DURATION:
			var cap := 6 if Travel.TYPES[model.current] in ["town","plains"] else 4
			# A wiped house must have at least one deployable retainer.
			var wait_days := house.duration()
			for member in house.roster:
				if not house.away(member):
					wait_days = mini(wait_days,house.remaining(member,model.days))
			model.days += wait_days
			rival.expire(model.days)
			deployment = Deployment.new(house,model.days,cap)
			score(true)
		return
	if nights > 0:
		advance_night(delta)
		return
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
		rival.walk(model, progress)
		if progress >= 1.0:
			progress = 0.0
			retainer.distance = 0.0
			model.arrive()
			settle_day()
			if model.remaining.is_empty():
				caret = model.caret_anchor(model.current)
				cue("arrival")
			else:
				stop_remaining = STOP_SECONDS
	if not model.remaining.is_empty():
		center_on(hero.y)
	elif departure == null and not orders.opened and not roster.opened and not pub.opened and not shop.opened and not rival.engaged:
		move_caret(delta)
	scroll_y = move_toward(scroll_y, target_y, delta * 760.0)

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
	draw_screen()
	if house.report != "" and field == null and deployment == null and not rival.engaged and not pub.opened and not shop.opened and not orders.opened and not roster.opened:
		draw_set_transform(Vector2.ZERO)
		panel(Rect2(12,315,390,33))
		text_at(12,337,390,house.report,13,GOLD)
	if notice_ticks > 0:
		draw_set_transform(Vector2.ZERO)
		panel(Rect2(486,8,146,26))
		text_at(486,26,146,notice,13,GOLD)

func draw_screen() -> void:
	if opening.speaking:
		field.draw(self)
		opening.draw(self)
		return
	if field != null and field.mode != "Results":
		field.draw(self)
		return
	draw_set_transform(Vector2(0, -roundf(scroll_y)))
	draw_texture(land, Vector2.ZERO)
	if deployment != null:
		draw_set_transform(Vector2.ZERO)
		draw_rect(Rect2(0,0,640,360),Color("10292c88"))
		deployment.draw(self)
		return
	for region in [[477, 257, "E Z O"], [115, 421, "S E A   O F   J A P A N"], [475, 1110, "P A C I F I C"], [380, 1280, "K Y U S H U"]]:
		text_at(region[0]-100, region[1], 200, region[2], 11, Color("fff1c8bb"))
	for crossing in Travel.CROSSINGS:
		var waterway := model.road(crossing.x, crossing.y)
		draw_polyline(waterway.get_baked_points(), Color("fff0bf"), 5)
		draw_dashes(waterway, Color("376676"))
	for i in range(Travel.POINTS.size()):
		var p: Vector2 = Travel.POINTS[i]
		var kind: String = Travel.TYPES[i]
		var icon: Texture2D = icons[kind]
		# Ease the landmark into the background as the retainer steps onto it.
		var opacity := lerpf(0.48, 1.0, smoothstep(0.0, 32.0, p.distance_to(hero)))
		var anchor := Vector2(-icon.get_width() / 2, 6 - icon.get_height())
		if kind == "blank":
			anchor = -(icon.get_size() / 2).floor()
			draw_texture(icon, p + anchor + Vector2.DOWN, Color(0.35, 0.22, 0.12, opacity))
		draw_texture(icon, p + anchor, Color(1, 1, 1, opacity))
		if i in house.territories:
			var pole: Vector2 = p+Vector2(-24,-39)
			draw_rect(Rect2(pole,Vector2(2,31)),INK)
			draw_rect(Rect2(pole+Vector2(-1,-1),Vector2(4,3)),GOLD)
			draw_rect(Rect2(pole+Vector2(1,2),Vector2(13,20)),INK)
			draw_rect(Rect2(pole+Vector2(2,3),Vector2(11,18)),Color("206094"))
			for stripe in [7,11]:
				draw_rect(Rect2(pole+Vector2(2,stripe),Vector2(11,2)),PAPER)
		if i == house.objective():
			var pin: Vector2 = p+Vector2(19,-41)
			draw_rect(Rect2(pin,Vector2(2,27)),INK)
			draw_colored_polygon(PackedVector2Array([pin,pin+Vector2(19,6),pin+Vector2(0,13)]),GOLD)
			draw_rect(Rect2(pin+Vector2(3,4),Vector2(5,5)),Color("a3442f"))
		var occupied := i == model.current and model.remaining.is_empty() and departure == null
		if field == null and not rival.engaged and kind != "blank" and (occupied or i == model.cursor):
			draw_rect(Rect2(p + Vector2(-34,8),Vector2(68,18)),INK)
			text_at(p.x-34,p.y+22,68,Travel.NAMES[i],12,GOLD if model.cursor==i else PAPER)
	var traveling := not model.remaining.is_empty()
	var scroll := Vector2(0, roundf(scroll_y))
	if rival.engaged:
		draw_set_transform(Vector2.ZERO)
		rival.draw(self,scroll)
		return
	retainer.draw(self, hero - scroll, elapsed, Color.WHITE, 0.0, false, false, house.roster[0])
	if field != null:
		draw_set_transform(Vector2.ZERO)
		field.view.results(self,field)
		return
	draw_set_transform(-scroll)
	var tip := model.caret_anchor(model.cursor) if traveling else caret
	if impact > 0.0:
		draw_arc(tip, 4 + impact * 17, 0, TAU, 24, Color(GOLD, 1.0 - impact), 2)
	draw_tanto(tip.round() - scroll)
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(630,47,4,250),Color("162e3277"))
	var scale_y := 250.0 / MAP_SIZE.y
	draw_rect(Rect2(630,47 + scroll_y * scale_y,4,VIEW_HEIGHT * scale_y),PAPER)
	var date_label := "SUMMER   /   " + model.calendar()
	var width := ceilf(ThemeDB.fallback_font.get_string_size(date_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x) + 24
	panel(Rect2(10,10,width,32))
	text_at(10,31,width,date_label,13,GOLD)
	rival.draw(self,scroll)
	if nights > 0:
		var night := sin(PI*night_phase)
		draw_rect(Rect2(0,0,640,360),Color(Color("10133b"),night*0.76))
		for i in 55:
			var p := Vector2((i*89+20)%640,(i*i*13+16)%240)
			draw_rect(Rect2(p,Vector2.ONE*2),Color(PAPER,night*0.8))
		draw_circle(Vector2(505,83),24,Color(GOLD,night))
		draw_circle(Vector2(514,76),21,Color(Color("282346"),night))
		panel(Rect2(195,276,250,41))
		text_at(195,303,250,"Resting    /    "+model.calendar(1),16,GOLD)
		return
	if not traveling and model.cursor >= 0 and house.ranks.Espionage >= 2:
		for party in rival.parties:
			if party.site == model.cursor:
				var intel := "Red Pine %s   /   Lv %d" % [house.COMPANIES[party.company],house.level]
				if house.ranks.Espionage >= 4:
					intel += "    •    %d days left" % (party.expires_on-model.days)
				var show_team: bool = house.ranks.Espionage >= 3
				var panel_y := 224 if party.feet.y-scroll_y < 160 else 10
				panel(Rect2(216,panel_y,409,89 if show_team else 32))
				text_at(216,panel_y+21,409,intel,13,GOLD)
				if show_team:
					var count := 5 if Travel.TYPES[party.site] in ["town","plains"] else 3
					var jobs := house.company_jobs(party.company,count)
					var slot_width := 400.0/count
					for i in jobs.size():
						var frame := portraits.pose(jobs[i],true)
						var x := 220+slot_width*i
						var size := roundi(35.0*frame.get_width()/frame.get_height())
						draw_texture_rect(frame,Rect2(roundf(x+(slot_width-size)/2),panel_y+29,size,35),false)
						text_at(x,panel_y+79,slot_width,jobs[i],10)
	if orders.opened:
		orders.draw(self)
	elif pub.opened:
		pub.draw(self)
	elif shop.opened:
		shop.draw(self)
	elif roster.opened:
		roster.draw(self)
	elif not traveling and departure == null and model.cursor == model.current:
		var hint := "J   Deploy" if house.objective() == model.current else ""
		if Travel.TYPES[model.current] == "town":
			hint = "P   Pub      "+("J   Outfitter" if hint == "" else "O   Shop    "+hint)
		if hint != "":
			panel(Rect2(410,320,216,28))
			text_at(410,339,216,hint,13,GOLD)
