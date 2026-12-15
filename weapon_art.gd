extends Resource

# Pixel anchors in the unmirrored, right-facing sprite.
@export var sprite: Texture2D
@export var grip: Vector2
@export var second_grip: Vector2
@export var tip: Vector2
@export var string_top: Vector2
@export var string_bottom: Vector2

# Sprite-space metadata. Reuse this resource across equipment with the
# same artwork, or duplicate it and swap textures for a new colorway.
enum Family { STANDARD, COMPACT, HEAVY }
@export var family := Family.STANDARD
@export var sheath: Texture2D
@export var sheath_origin: Vector2
@export var collar: Vector2
@export var carry_scale := 0.88

func idle_scale() -> float:
	return minf(0.82,21.5/grip.distance_to(tip))

func approach() -> float:
	match family:
		Family.COMPACT: return minf(13,(31-grip.distance_to(tip))*0.75)
		Family.HEAVY: return maxf(-9,(31-grip.distance_to(tip))*0.75)
		_: return 0.0
