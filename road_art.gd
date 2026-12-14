extends RefCounted

const Travel = preload("res://travel.gd")
const RADIUS := 5

# Bake the roads once onto the map. Keep the nearest segment's distance at
# bends so overlapping strokes never leave seams or darken a junction.
static func paint(map: Image, model: Travel) -> void:
	var distances := {}
	for link in Travel.ROADS:
		if Vector2i(link[0], link[1]) in Travel.CROSSINGS:
			continue
		var path := model.road(link[0], link[1]).get_baked_points()
		for i in range(1, path.size()):
			var a := path[i - 1]
			var b := path[i]
			var bounds := Rect2(a, Vector2.ZERO).expand(b).grow(RADIUS)
			for y in range(floori(bounds.position.y), ceili(bounds.end.y)):
				for x in range(floori(bounds.position.x), ceili(bounds.end.x)):
					var pixel := Vector2i(x, y)
					var p := Vector2(pixel) + Vector2(0.5, 0.5)
					var nearest := Geometry2D.get_closest_point_to_segment(p, a, b)
					var distance := p.distance_to(nearest)
					if distance < distances.get(pixel, RADIUS):
						distances[pixel] = distance

	var rng := RandomNumberGenerator.new()
	rng.seed = 1573
	for pixel: Vector2i in distances:
		var grain := rng.randf()
		var d: float = distances[pixel] + (grain - 0.5) * 0.85
		if d > 4.0:
			continue
		var soil := Color("99663d")
		# Two worn ruts, a lighter raised center and broken earthen banks.
		var rut := 1.0 - smoothstep(0.15, 1.0, absf(d - 1.35))
		soil = soil.lerp(Color("63452f"), rut * 0.46)
		soil = soil.lerp(Color("412f24"), smoothstep(2.05, 2.95, d))
		soil = soil.lightened(maxf(0, grain - 0.6) * 0.31).darkened(maxf(0, 0.6 - grain) * 0.21)
		if grain > 0.975 and d < 2.6:
			soil = Color("d3aa71")
		var edge := smoothstep(2.95, 4.0, d)
		map.set_pixelv(pixel, soil.lerp(map.get_pixelv(pixel), edge))

	# The two Kyoto roads cross the painted river between locations.
	paint_bridge(map, model.road(0, 1), Vector2(196, 882))
	paint_bridge(map, model.road(0, 2), Vector2(277, 860))

static func paint_bridge(map: Image, road: Curve2D, river: Vector2) -> void:
	var distance := road.get_closest_offset(river)
	var center := road.sample_baked(distance)
	var along := (road.sample_baked(distance + 7) - road.sample_baked(distance - 7)).normalized()
	for y in range(-10, 11):
		for x in range(-10, 11):
			var pixel := Vector2i(center) + Vector2i(x, y)
			var offset := Vector2(pixel) + Vector2(0.5, 0.5) - center
			var across := absf(offset.cross(along))
			var length := offset.dot(along)
			if across > 5.5 or absf(length) > 8.0:
				continue
			var wood := Color("44291c")
			if across < 3.5:
				wood = [Color("724528"), Color("ce9657"), Color("ac713f")][posmod(floori(length), 3)]
			elif across < 4.5:
				wood = Color("efbd76")
			map.set_pixelv(pixel, wood)
