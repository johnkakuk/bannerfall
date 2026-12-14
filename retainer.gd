extends RefCounted

const SHEET = preload("res://art/retainer.png")
# Source rows face S, SE, E, NE, N. Frame centers and baselines account for
# the hand-spaced poses in the source. Each region is 216 by 288 pixels.
const BASELINES = [
	[Vector2i(192, 293), Vector2i(510, 305), Vector2i(831, 305)],
	[Vector2i(192, 595), Vector2i(511, 604), Vector2i(834, 606)],
	[Vector2i(198, 891), Vector2i(514, 896), Vector2i(837, 896)],
	[Vector2i(190, 1183), Vector2i(512, 1185), Vector2i(831, 1192)],
	[Vector2i(190, 1495), Vector2i(510, 1502), Vector2i(829, 1507)],
]
# Clockwise from east in screen coordinates.
const ROWS = [2, 1, 0, 1, 2, 3, 4, 3]
const CYCLE = [1, 0, 2, 0]
const FRAME_SIZE := Vector2i(36, 48)
const STEP_PIXELS := 22.0
var frames: Array[Texture2D] = []
var facing := 0 # E, SE, S, SW, W, NW, N, NE
var distance := 0.0

func _init() -> void:
	# Sample once at map resolution. Downsampling the complete atlas at draw
	# time with nearest filtering would lose the facial and clothing details.
	var source := SHEET.get_image()
	for row in BASELINES:
		for foot in row:
			var frame := source.get_region(Rect2i(foot - Vector2i(108, 287), Vector2i(216, 288)))
			frame.resize(FRAME_SIZE.x, FRAME_SIZE.y, Image.INTERPOLATE_LANCZOS)
			frames.append(ImageTexture.create_from_image(frame))

func walk(tangent: Vector2, pixels: float) -> void:
	# A small angular dead band keeps a nearly diagonal road from flickering.
	if distance == 0.0 or absf(angle_difference(facing * PI / 4, tangent.angle())) > deg_to_rad(27):
		facing = posmod(roundi(tangent.angle() / (PI / 4)), 8)
	distance += pixels

func draw(canvas: Node2D, feet: Vector2, elapsed: float) -> void:
	var walking := distance > 0.0
	var direction := facing if walking else 2
	var row: int = ROWS[direction]
	var phase := distance / STEP_PIXELS
	var pose: int = CYCLE[int(phase * 2) % 4] if walking else 0
	var lift := roundf(2.0 * sin(PI * phase) ** 2) if walking else roundf(0.5 + 0.5 * sin(elapsed * 3))
	canvas.draw_set_transform(feet, 0, Vector2(1, 0.32))
	canvas.draw_circle(Vector2.ZERO, 13, Color("211c2a66"))
	# Reverse the second northbound contact so the leading foot alternates.
	var flip := direction in [3, 4, 5] or (direction == 6 and pose == 2)
	canvas.draw_set_transform(feet, 0, Vector2(-1 if flip else 1, 1))
	# Side strides use a lower source baseline to clear the preceding row.
	if row == 2 and pose != 0:
		lift -= 2.0
	canvas.draw_texture(frames[row * 3 + pose], Vector2(-18, -44 - lift))
