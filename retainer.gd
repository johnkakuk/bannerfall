extends RefCounted

const SHEET = preload("res://art/retainer.png")
# The 25° sheet faces S, SE, E, NE, N. Columns are rest and two strides.
const COLUMN_X = [183, 511, 840]
const ROW_Y = [0, 306, 610, 910, 1214]
const CELL_SIZE := Vector2i(228, 304)
# Lowest sandal pixel of each pose, measured from the top of the sheet.
const BASELINES = [
	[294, 302, 299],
	[598, 605, 605],
	[900, 900, 900],
	[1195, 1196, 1200],
	[1510, 1512, 1511],
]
# Clockwise from east in screen coordinates.
const ROWS = [2, 1, 0, 1, 2, 3, 4, 3]
const CYCLE = [1, 0, 2, 0]
const FRAME_SIZE := Vector2i(36, 48)
const STRIDE_SECONDS := 0.52
const MARCH_SECONDS := 0.96

static func cycle(time: float, moving: bool) -> float:
	return fposmod(time / (STRIDE_SECONDS if moving else MARCH_SECONDS),1.0) * 44.0 + 0.001
var frames: Array[Texture2D] = []
var facing := 2 # E, SE, S, SW, W, NW, N, NE
var distance := 0.0

func _init() -> void:
	# Sample once at map resolution. Downsampling the complete atlas at draw
	# time with nearest filtering would lose the facial and clothing details.
	var source := SHEET.get_image()
	for y in ROW_Y:
		for x in COLUMN_X:
			var origin := Vector2i(x - CELL_SIZE.x / 2, y)
			var frame := source.get_region(Rect2i(origin, CELL_SIZE))
			frame.resize(FRAME_SIZE.x, FRAME_SIZE.y, Image.INTERPOLATE_LANCZOS)
			frames.append(ImageTexture.create_from_image(frame))

func walk(tangent: Vector2, pixels: float) -> void:
	# A small angular dead band keeps a nearly diagonal road from flickering.
	if distance == 0.0 or absf(angle_difference(facing * PI / 4, tangent.angle())) > deg_to_rad(27):
		facing = posmod(roundi(tangent.angle() / (PI / 4)), 8)
	distance += pixels

func draw(canvas: Node2D, feet: Vector2, elapsed: float, tint := Color.WHITE, jump := 0.0, combat := false, planted := false) -> void:
	var travel := distance if combat else cycle(elapsed,distance>0)
	var walking := travel > 0.0
	var row: int = ROWS[facing]
	var phase := travel / 22.0
	var pose: int = CYCLE[int(phase * 2) % 4] if walking else 0
	var lift := roundf(2.0 * sin(PI * phase) ** 2) if walking and not planted and distance > 0 else 0.0
	canvas.draw_set_transform(feet, 0, Vector2(1, 0.32))
	canvas.draw_circle(Vector2.ZERO, 13, Color("211c2a66"))
	# Reverse the second northbound contact so the leading foot alternates.
	var flip := facing in [3, 4, 5] or (facing == 6 and pose == 2)
	canvas.draw_set_transform(feet, 0, Vector2(-1 if flip else 1, 1))
	var foot_y := roundf((BASELINES[row][pose] - ROW_Y[row]) * float(FRAME_SIZE.y) / CELL_SIZE.y)
	canvas.draw_texture(frames[row * 3 + pose], Vector2(-18, 4 - foot_y - lift - jump), tint)
