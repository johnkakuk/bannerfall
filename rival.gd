extends RefCounted

const Travel = preload("res://travel.gd")
var actor := preload("res://retainer.gd").new()
var site := -1
var goal := -1
var feet := Vector2.ZERO
var engaged := false
var timer := 0.0

func challenge(map: Travel) -> void:
	if site >= 0:
		site = -1
		return
	var target := map.adjacent(map.current)[0] as int
	if map.cursor >= 0 and map.cursor != map.current:
		target = map.route(map.current,map.cursor)[0]
	for neighbor in map.adjacent(target):
		if neighbor != map.current:
			site = neighbor
			break
	feet = Travel.POINTS[site]
	actor.distance = 0.0

func plan(map: Travel) -> void:
	if site >= 0:
		var path := map.route(site,map.remaining.front())
		goal = path[0] if not path.is_empty() else map.current

func walk(map: Travel, progress: float) -> void:
	if site < 0:
		return
	var next := map.road_position(site,goal,progress)
	actor.walk(next-feet,feet.distance_to(next))
	feet = next

func arrive(map: Travel) -> void:
	if site < 0:
		return
	site = goal
	actor.distance = 0.0
	if site == map.current:
		map.remaining.clear()
		map.cursor = map.current
		engaged = true
		timer = 0.0
	elif not map.remaining.is_empty():
		plan(map)

func clear() -> void:
	site = -1
	engaged = false

func draw(w: Node2D, scroll: Vector2) -> void:
	if site < 0:
		return
	var p := feet.round() - scroll
	if engaged:
		p.x += 24
		actor.facing = 4
	actor.draw(w,p,w.elapsed,Color("ff9282"))
	w.draw_set_transform(Vector2.ZERO)
	w.draw_rect(Rect2(p.x+12,p.y-50,2,44),w.INK)
	w.draw_rect(Rect2(p.x+14,p.y-50,12,27),Color("a4332c"))
	w.draw_circle(p + Vector2(20,-42),4,w.PAPER)
	if engaged:
		var t := smoothstep(0.0,0.55,timer)
		var x := roundf(320*(1-t))
		w.draw_rect(Rect2(-x,138,320,68),w.INK)
		w.draw_rect(Rect2(320+x,138,320,68),Color("922e25"))
		w.text_at(-x,179,320,"YOUR HOUSE",20,w.GOLD)
		w.text_at(320+x,179,320,"RIVAL HOUSE",20)
		if timer >= 0.6:
			w.panel(Rect2(184,216,272,34))
			w.text_at(184,238,272,"J   Deploy     /     K   Withdraw",13)
