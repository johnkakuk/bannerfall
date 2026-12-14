extends RefCounted

const Gait = preload("res://gait.gd")
const SHEET = preload("res://art/retainer.png")
const HALF_SHEET = preload("res://art/battle/retainer_half.png")
# The 25° sheet faces S, SE, E, NE, N. Columns are rest and two strides.
const COLUMN_X = [183, 511, 840, 511, 840]
const ROW_Y = [0, 306, 610, 910, 1214]
const CELL_SIZE := Vector2i(228, 304)
# Lowest sandal pixel of each pose, measured from the top of the sheet.
const BASELINES = [
	[294, 302, 299, 295, 295],
	[598, 605, 605, 597, 598],
	[900, 900, 900, 898, 899],
	[1195, 1196, 1200, 1191, 1193],
	[1510, 1512, 1511, 1502, 1502],
]
# Clockwise from east in screen coordinates.
const ROWS = [2, 1, 0, 1, 2, 3, 4, 3]
# Full stride, half step, passing pose, then the opposite foot.
const CYCLE = [1, 3, 0, 4, 2, 4, 0, 3]
const FRAME_SIZE := Vector2i(36, 48)
const STRIDE_SECONDS := 0.52
const MARCH_SECONDS := 0.96

static func cycle(time: float, moving: bool) -> float:
	return fposmod(time / (STRIDE_SECONDS if moving else MARCH_SECONDS),1.0) * 44.0 + 0.001

static func pose_index(travel: float) -> int:
	return CYCLE[Gait.beat(travel)] if travel > 0 else 0

var frames: Array[Texture2D] = []
var facing := 2 # E, SE, S, SW, W, NW, N, NE
var distance := 0.0

func _init() -> void:
	# Sample once at map resolution. Downsampling the complete atlas at draw
	# time with nearest filtering would lose the facial and clothing details.
	var original := SHEET.get_image()
	var half_steps := HALF_SHEET.get_image()
	for y in ROW_Y:
		for i in COLUMN_X.size():
			var source := original if i < 3 else half_steps
			var x: int = COLUMN_X[i]
			var origin := Vector2i(x - CELL_SIZE.x / 2, y)
			var frame := source.get_region(Rect2i(origin, CELL_SIZE))
			frame.resize(FRAME_SIZE.x, FRAME_SIZE.y, Image.INTERPOLATE_LANCZOS)
			frames.append(ImageTexture.create_from_image(frame))

func walk(tangent: Vector2, pixels: float) -> void:
	# A small angular dead band keeps a nearly diagonal road from flickering.
	if distance == 0.0 or absf(angle_difference(facing * PI / 4, tangent.angle())) > deg_to_rad(27):
		facing = posmod(roundi(tangent.angle() / (PI / 4)), 8)
	distance += pixels

func draw(canvas: Node2D, feet: Vector2, elapsed: float, tint := Color.WHITE, jump := 0.0, combat := false, planted := false, attacking := false) -> void:
	var travel := distance if combat else cycle(elapsed,distance>0)
	var walking := travel > 0.0
	var row: int = ROWS[facing]
	var phase := travel / 22.0
	var pose := pose_index(travel)
	var stride := walking and not attacking
	if stride and pose in [1,2]:
		pose += 2
	var lift := roundf(2.0 * sin(PI * phase) ** 2) if walking and not planted and distance > 0 else 0.0
	canvas.draw_set_transform(feet, 0, Vector2(1, 0.32))
	canvas.draw_circle(Vector2.ZERO, 13, Color("211c2a66"))
	# Reverse the second northbound contact so the leading foot alternates.
	var flip := facing in [3, 4, 5] or (facing == 6 and pose in [2,4])
	canvas.draw_set_transform(feet, 0, Vector2(-1 if flip else 1, 1))
	var foot_y := roundf((BASELINES[row][pose] - ROW_Y[row]) * float(FRAME_SIZE.y) / CELL_SIZE.y)
	var frame := frames[row * COLUMN_X.size() + pose]
	if stride:
		canvas.draw_set_transform(feet-Vector2(0,jump),0,Vector2(-1 if flip else 1,1))
		Gait.draw(canvas,row,Gait.beat(travel),Color("493641"))
		var region := Rect2(0,0,36,foot_y-8)
		canvas.draw_texture_rect_region(frame,Rect2(-18,3-foot_y-lift,36,region.size.y),region,tint)
	else:
		canvas.draw_texture(frame, Vector2(-18, 4 - foot_y - lift - jump), tint)
