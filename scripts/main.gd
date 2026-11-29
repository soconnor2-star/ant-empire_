extends Node2D

const WORLD_W := 960.0
const WORLD_H := 540.0
const GROUND_Y := 252.0
const TILE := 32.0
const NEST := Vector2(480, 365)
const QUEEN_SPEED := 112.0
const WORKER_SPEED := 48.0

var rng := RandomNumberGenerator.new()
var world_seed := 0
var terrain_blocks: Array[Dictionary] = []
var trees: Array[Dictionary] = []
var rocks: Array[Dictionary] = []
var food_spots: Array[Vector2] = []
var tunnels: Array[Vector2] = []
var queen := Vector2(480, 222)
var queen_target := Vector2(480, 222)
var queen_moving := false
var queen_facing := 0.0
var tunnel_mark := Vector2(480, 252)
var brood: Array[Dictionary] = []
var workers: Array[Dictionary] = []
var food := 8
var day := 1
var elapsed := 0.0
var message := ""
var message_time := 4.0

func _ready() -> void:
	_generate_world()
	_add_brood()
	_add_brood()
	_add_brood()
	_set_message("화면을 터치해 여왕개미를 이동시키세요.")
	queue_redraw()

func _generate_world() -> void:
	world_seed = int(Time.get_unix_time_from_system()) + randi()
	rng.seed = world_seed
	terrain_blocks.clear()
	trees.clear()
	rocks.clear()
	food_spots.clear()
	tunnels.clear()
	brood.clear()
	workers.clear()
	food = 8
	day = 1
	queen = Vector2(480, 222)
	queen_target = queen
	queen_moving = false
	queen_facing = 0.0
	tunnels.append(Vector2(480, GROUND_Y))
	tunnels.append(NEST)
	# Block-based underground soil with small randomized color variations.
	for row in range(8, 17):
		for col in range(0, 30):
			var shade := rng.randf_range(-0.055, 0.055)
			var base := Color("#8d5b3b")
			var tint := Color(
				clampf(base.r + shade, 0.0, 1.0),
				clampf(base.g + shade * 0.65, 0.0, 1.0),
				clampf(base.b + shade * 0.35, 0.0, 1.0),
				1.0
			)
			terrain_blocks.append({
				"rect": Rect2(col * TILE, row * TILE, TILE, TILE),
				"color": tint
			})
	# Random surface trees, stones and food.
	for i in range(rng.randi_range(8, 13)):
		trees.append({
			"x": rng.randf_range(45.0, 910.0),
			"h": rng.randf_range(48.0, 95.0),
			"w": rng.randf_range(18.0, 30.0)
		})
	for i in range(rng.randi_range(7, 12)):
		rocks.append(Vector2(rng.randf_range(25.0, 935.0), GROUND_Y - rng.randf_range(5.0, 13.0)))
	for i in range(rng.randi_range(6, 10)):
		food_spots.append(Vector2(rng.randf_range(35.0, 925.0), GROUND_Y - rng.randf_range(12.0, 27.0)))
	tunnel_mark = Vector2(480, GROUND_Y)
	_set_message("새로운 지형이 생성되었습니다. 씨앗: %d" % world_seed)

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= 60.0:
		elapsed -= 60.0
		day += 1
		_set_message("DAY %d — 군집이 하루 더 생존했습니다." % day)
	if message_time > 0.0:
		message_time -= delta
	_update_queen(delta)
	_update_brood(delta)
	_update_workers(delta)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_handle_tap(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_tap(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			_generate_world()
			_add_brood()
			_add_brood()
			_add_brood()
		elif event.keycode == KEY_E:
			_lay_egg()
		elif event.keycode == KEY_F:
			_feed()

func _handle_tap(pos: Vector2) -> void:
	# Top-right seed button creates a completely new map.
	if pos.x > 790.0 and pos.y < 76.0:
		_generate_world()
		_add_brood()
		_add_brood()
		_add_brood()
		return
	# Bottom action buttons.
	if pos.y > 475.0:
		if pos.x < 320.0:
			_lay_egg()
		elif pos.x < 640.0:
			_feed()
		else:
			_generate_world()
			_add_brood()
			_add_brood()
			_add_brood()
		return
	var destination := Vector2(clampf(pos.x, 22.0, 938.0), clampf(pos.y, 190.0, 445.0))
	queen_target = destination
	queen_moving = true
	_set_message("여왕개미가 지정한 위치로 이동합니다.")

func _update_queen(delta: float) -> void:
	if not queen_moving:
		return
	var direction := queen_target - queen
	if direction.length() < 4.0:
		queen = queen_target
		queen_moving = false
		return
	queen_facing = direction.angle()
	var step := direction.normalized() * QUEEN_SPEED * delta
	if step.length() > direction.length():
		step = direction
	queen += step
	# Carve a connected passage as the queen travels underground.
	if queen.y > GROUND_Y - 3.0 and queen.distance_to(tunnel_mark) >= 17.0:
		tunnels.append(queen)
		tunnel_mark = queen

func _lay_egg() -> void:
	if food < 1:
		_set_message("먹이가 부족해요. 일개미가 먹이를 가져올 때까지 기다리세요.")
		return
	food -= 1
	var brood_pos := NEST + Vector2(rng.randf_range(-25.0, 25.0), rng.randf_range(-16.0, 16.0))
	brood.append({"stage":0, "age":0.0, "pos":brood_pos})
	_set_message("여왕개미가 알을 낳았습니다.")

func _add_brood() -> void:
	var brood_pos := NEST + Vector2(rng.randf_range(-24.0, 24.0), rng.randf_range(-14.0, 14.0))
	brood.append({"stage":0, "age":0.0, "pos":brood_pos})

func _feed() -> void:
	if food <= 0:
		_set_message("저장된 먹이가 없습니다.")
		return
	food -= 1
	for larva in brood:
		if int(larva["stage"]) == 1:
			larva["age"] += 7.0
	_set_message("유충에게 먹이를 공급했습니다.")

func _update_brood(delta: float) -> void:
	for i in range(brood.size() - 1, -1, -1):
		brood[i]["age"] += delta
		if brood[i]["age"] >= 12.0:
			brood[i]["age"] = 0.0
			brood[i]["stage"] = int(brood[i]["stage"]) + 1
			if int(brood[i]["stage"]) >= 3:
				_spawn_worker(brood[i]["pos"])
				brood.remove_at(i)
				_set_message("새로운 일개미가 태어났습니다.")

func _spawn_worker(pos: Vector2) -> void:
	var target: Vector2 = food_spots[rng.randi_range(0, food_spots.size() - 1)]
	workers.append({
		"pos":pos, "target":target, "carrying":false,
		"wait":0.0, "facing":0.0
	})

func _update_workers(delta: float) -> void:
	for ant in workers:
		var pos: Vector2 = ant["pos"]
		var target: Vector2 = ant["target"]
		var direction := target - pos
		if direction.length() > 5.0:
			ant["facing"] = direction.angle()
			pos += direction.normalized() * WORKER_SPEED * delta
		else:
			ant["wait"] += delta
			if ant["wait"] >= 1.0:
				ant["wait"] = 0.0
				if not ant["carrying"]:
					ant["carrying"] = true
					ant["target"] = NEST
				else:
					ant["carrying"] = false
					food += 1
					ant["target"] = food_spots[rng.randi_range(0, food_spots.size() - 1)]
		ant["pos"] = pos

func _set_message(value: String) -> void:
	message = value
	message_time = 3.5

func _draw() -> void:
	# Sky, distant hills and grassy ground.
	draw_rect(Rect2(0, 0, WORLD_W, WORLD_H), Color("#8ac8df"))
	draw_circle(Vector2(820, 65), 30.0, Color("#ffe7a1"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, 190), Vector2(150, 130), Vector2(290, 188),
		Vector2(450, 120), Vector2(640, 190), Vector2(810, 135),
		Vector2(960, 185), Vector2(960, 260), Vector2(0, 260)
	]), Color("#78a96d"))
	draw_rect(Rect2(0, GROUND_Y, WORLD_W, 26), Color("#4f8c43"))
	for x in range(0, 960, 16):
		draw_rect(Rect2(x, GROUND_Y - 3, 12, 7), Color("#65a94e"))
	# Random voxel trees.
	for tree in trees:
		var x: float = tree["x"]
		var h: float = tree["h"]
		var w: float = tree["w"]
		draw_rect(Rect2(x - 5, GROUND_Y - h * 0.48, 10, h * 0.48), Color("#6e4930"))
		draw_rect(Rect2(x - w * 0.5, GROUND_Y - h, w, h * 0.52), Color("#397b42"))
		draw_rect(Rect2(x - w * 0.5 + 5, GROUND_Y - h + 7, w * 0.45, h * 0.25), Color("#57994d"))
	# Soil blocks.
	for block in terrain_blocks:
		draw_rect(block["rect"], block["color"])
		var r: Rect2 = block["rect"]
		draw_line(r.position + Vector2(0, TILE), r.position + Vector2(TILE, TILE), Color("#65412f"), 1.0)
		draw_line(r.position + Vector2(TILE, 0), r.position + Vector2(TILE, TILE), Color("#65412f"), 1.0)
	# Underground cutaway dark backing and tunnel network.
	draw_rect(Rect2(0, GROUND_Y + 4, WORLD_W, 284), Color(0.18, 0.11, 0.08, 0.18))
	for i in range(tunnels.size() - 1):
		draw_line(tunnels[i], tunnels[i + 1], Color("#4b3023"), 31.0, true)
		draw_line(tunnels[i], tunnels[i + 1], Color("#c79a69"), 22.0, true)
	draw_circle(NEST, 45.0, Color("#c79a69"))
	draw_circle(NEST, 36.0, Color("#4b3023"))
	# Random stones and food.
	for rock in rocks:
		draw_rect(Rect2(rock.x - 9, rock.y - 7, 18, 12), Color("#777b78"))
		draw_rect(Rect2(rock.x - 5, rock.y - 11, 10, 5), Color("#a0a39c"))
	for spot in food_spots:
		draw_rect(Rect2(spot.x - 7, spot.y - 5, 14, 10), Color("#e5a83c"))
		draw_rect(Rect2(spot.x - 3, spot.y - 8, 6, 4), Color("#f7d16a"))
	# Brood in the nursery.
	for item in brood:
		var p: Vector2 = item["pos"]
		var stage := int(item["stage"])
		if stage == 0:
			draw_rect(Rect2(p.x - 6, p.y - 3, 12, 7), Color("#fff0d4"))
			draw_rect(Rect2(p.x - 4, p.y - 5, 8, 3), Color("#fff8e8"))
		elif stage == 1:
			draw_rect(Rect2(p.x - 6, p.y - 5, 12, 10), Color("#e9d2a4"))
			draw_rect(Rect2(p.x - 3, p.y - 7, 7, 3), Color("#f6e5c6"))
		else:
			draw_rect(Rect2(p.x - 7, p.y - 4, 14, 8), Color("#d7c29e"))
	# Workers face their direction of travel.
	for ant in workers:
		_draw_voxel_ant(ant["pos"], ant["facing"], 0.62, false)
		if ant["carrying"]:
			draw_rect(Rect2(ant["pos"] + Vector2(7, -12).rotated(ant["facing"]), Vector2(6, 6)), Color("#e5a83c"))
	# Queen faces the destination direction.
	_draw_voxel_ant(queen, queen_facing, 1.18, true)
	_draw_hud()

func _draw_voxel_ant(pos: Vector2, angle: float, size: float, is_queen: bool) -> void:
	# Local +X is the ant's forward direction. Rotating the canvas makes
	# the head always point toward its movement direction.
	var scale_value := Vector2(size, size)
	draw_set_transform(pos, angle, scale_value)
	var shell := Color("#34221c") if is_queen else Color("#493027")
	var highlight := Color("#80543a") if is_queen else Color("#9a6542")
	var shadow := Color("#211815")
	var abdomen_width := 17.0 if is_queen else 10.0
	var abdomen_height := 13.0 if is_queen else 8.0
	# Six angular legs.
	for side in [-1.0, 1.0]:
		draw_line(Vector2(-3, side * 2), Vector2(-9, side * 9), shadow, 2.6)
		draw_line(Vector2(-9, side * 9), Vector2(-13, side * 11), shell, 2.3)
		draw_line(Vector2(1, side * 2), Vector2(0, side * 10), shadow, 2.6)
		draw_line(Vector2(0, side * 10), Vector2(4, side * 12), shell, 2.3)
		draw_line(Vector2(5, side * 1), Vector2(10, side * 7), shadow, 2.6)
		draw_line(Vector2(10, side * 7), Vector2(14, side * 8), shell, 2.3)
	# Three distinct, block-shaped body sections.
	draw_rect(Rect2(-18, -abdomen_height * 0.5, abdomen_width, abdomen_height), shadow)
	draw_rect(Rect2(-17, -abdomen_height * 0.5 - 2, abdomen_width - 2, abdomen_height - 3), shell)
	draw_rect(Rect2(-15, -abdomen_height * 0.5, 4, 3), highlight)
	draw_rect(Rect2(-1, -5, 8, 10), shell)
	draw_rect(Rect2(0, -5, 5, 3), highlight)
	draw_rect(Rect2(7, -6, 10, 12), shadow)
	draw_rect(Rect2(8, -6, 8, 9), shell)
	draw_rect(Rect2(13, -4, 3, 3), highlight)
	# Eyes and forward antennae.
	draw_rect(Rect2(13, -4, 2, 2), Color("#f5d5a0"))
	draw_line(Vector2(13, -5), Vector2(17, -10), shell, 1.8)
	draw_line(Vector2(16, -5), Vector2(21, -8), shell, 1.8)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_hud() -> void:
	draw_rect(Rect2(14, 12, 330, 72), Color(0.08, 0.11, 0.10, 0.84))
	draw_string(ThemeDB.fallback_font, Vector2(28, 40), "ANT EMPIRE  |  DAY %d" % day, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(28, 68), "FOOD %d   WORKERS %d   BROOD %d" % [food, workers.size(), brood.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#f5e4c8"))
	draw_rect(Rect2(785, 14, 160, 48), Color("#394b32"))
	draw_rect(Rect2(785, 14, 160, 48), Color("#c4d2a4"), false, 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(800, 44), "새 맵  [R]", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
	if message_time > 0.0:
		draw_rect(Rect2(180, 96, 600, 36), Color(0.08, 0.11, 0.10, 0.82))
		draw_string(ThemeDB.fallback_font, Vector2(195, 120), message, HORIZONTAL_ALIGNMENT_LEFT, 570, 15, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(18, 170), "지상 생태계", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#285b35"))
	draw_string(ThemeDB.fallback_font, Vector2(18, 285), "지하 개미집", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#f6d7ad"))
	_draw_button(Rect2(18, 478, 285, 48), "알 낳기")
	_draw_button(Rect2(337, 478, 285, 48), "유충 먹이")
	_draw_button(Rect2(656, 478, 285, 48), "새 맵 생성")

func _draw_button(rect: Rect2, label: String) -> void:
	draw_rect(rect, Color("#49362b"))
	draw_rect(rect, Color("#d6b58b"), false, 2.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(18, 30), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
