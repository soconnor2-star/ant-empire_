extends Node2D

const WORLD_W := 960.0
const GROUND_Y := 245.0
const NEST := Vector2(480, 365)
const FOOD_SPOTS := [Vector2(145, 220), Vector2(770, 215), Vector2(860, 228), Vector2(250, 230)]

var queen := Vector2(480, 225)
var tunnels: Array[Vector2] = [Vector2(480, 285), Vector2(480, 325), Vector2(480, 365)]
var brood: Array[Dictionary] = []
var workers: Array[Dictionary] = []
var food := 5
var day := 1
var elapsed := 0.0
var message := "여왕개미를 움직이고 굴을 파서 군집을 키우세요."
var message_time := 5.0
var selected_food := 0

func _ready() -> void:
	_add_brood()
	_add_brood()
	_add_brood()
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	if elapsed >= 60.0:
		elapsed = 0.0
		day += 1
		message = "새로운 하루가 시작되었습니다."
		message_time = 3.0
	if message_time > 0.0:
		message_time -= delta
	_update_brood(delta)
	_update_workers(delta)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_A, KEY_LEFT:
				queen.x = maxf(35.0, queen.x - 28.0)
			KEY_D, KEY_RIGHT:
				queen.x = minf(925.0, queen.x + 28.0)
			KEY_W, KEY_UP:
				queen.y = maxf(205.0, queen.y - 20.0)
			KEY_S, KEY_DOWN:
				queen.y = minf(390.0, queen.y + 20.0)
			KEY_SPACE:
				_dig()
			KEY_E:
				_lay_egg()
			KEY_F:
				_feed()
			KEY_R:
				queen = Vector2(480, 225)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch and event.pressed:
		_handle_touch(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_touch(event.position)

func _handle_touch(pos: Vector2) -> void:
	if pos.y > 465.0:
		if pos.x < 315.0:
			_dig()
		elif pos.x < 635.0:
			_lay_egg()
		else:
			_feed()
	elif pos.y < GROUND_Y:
		queen.x = clampf(pos.x, 35.0, 925.0)
		queen.y = GROUND_Y - 20.0
	else:
		queen.x = clampf(pos.x, 35.0, 925.0)
		queen.y = clampf(pos.y, 270.0, 390.0)

func _dig() -> void:
	var next_y := minf(420.0, tunnels[-1].y + 35.0)
	var next := Vector2(clampf(queen.x, 110.0, 850.0), next_y)
	tunnels.append(next)
	queen = next
	message = "굴을 팠습니다. 지하 공간이 확장되었습니다."
	message_time = 3.0

func _lay_egg() -> void:
	if food < 1:
		message = "산란할 먹이가 부족합니다. 먹이를 채집하거나 공급하세요."
		message_time = 3.0
		return
	food -= 1
	_add_brood()
	message = "알을 낳았습니다. 시간이 지나면 일개미로 성장합니다."
	message_time = 3.0

func _add_brood() -> void:
	brood.append({"stage":0, "age":0.0, "pos":Vector2(480 + randf_range(-28, 28), 370 + randf_range(-12, 12))})

func _feed() -> void:
	if food > 0:
		food -= 1
		for larva in brood:
			if int(larva.stage) == 1:
				larva.age += 8.0
		message = "유충에게 먹이를 공급했습니다."
	else:
		message = "저장된 먹이가 없습니다."
	message_time = 3.0

func _update_brood(delta: float) -> void:
	for i in range(brood.size() - 1, -1, -1):
		brood[i].age += delta
		if brood[i].age >= 12.0:
			brood[i].age = 0.0
			brood[i].stage = int(brood[i].stage) + 1
			if int(brood[i].stage) >= 3:
				_spawn_worker(brood[i].pos)
				brood.remove_at(i)
				message = "새로운 일개미가 태어났습니다!"
				message_time = 3.0

func _spawn_worker(pos: Vector2) -> void:
	workers.append({"pos":pos, "target":FOOD_SPOTS[randi() % FOOD_SPOTS.size()], "carrying":false, "wait":0.0})

func _update_workers(delta: float) -> void:
	for ant in workers:
		var target: Vector2 = ant.target
		var pos: Vector2 = ant.pos
		var direction := target - pos
		if direction.length() > 4.0:
			pos += direction.normalized() * 38.0 * delta
		else:
			ant.wait += delta
			if ant.wait >= 1.0:
				ant.wait = 0.0
				if not ant.carrying:
					ant.carrying = true
					ant.target = NEST
				else:
					ant.carrying = false
					food += 1
					ant.target = FOOD_SPOTS[randi() % FOOD_SPOTS.size()]
		ant.pos = pos

func _draw() -> void:
	# Sky and distant landscape
	draw_rect(Rect2(0, 0, WORLD_W, GROUND_Y), Color("#83c8e8"))
	draw_circle(Vector2(825, 65), 31, Color("#ffe28a"))
	draw_rect(Rect2(0, 205, WORLD_W, 48), Color("#5f9d4c"))
	for x in range(25, 960, 75):
		draw_line(Vector2(x, 222), Vector2(x - 7, 204), Color("#397a3b"), 4.0)
		draw_line(Vector2(x, 222), Vector2(x + 8, 207), Color("#397a3b"), 4.0)
	# Soil cross-section
	draw_rect(Rect2(0, GROUND_Y, WORLD_W, 295), Color("#9a6844"))
	draw_rect(Rect2(0, 250, WORLD_W, 290), Color("#795036"))
	for i in range(70):
		var px := float((i * 137) % 950 + 5)
		var py := float(260 + (i * 71) % 270)
		draw_circle(Vector2(px, py), 1.5, Color("#bd8a5c"))
	# Tunnel network
	for i in range(tunnels.size() - 1):
		draw_line(tunnels[i], tunnels[i + 1], Color("#4a3026"), 25.0)
		draw_line(tunnels[i], tunnels[i + 1], Color("#d5ad7b"), 17.0)
	draw_circle(NEST, 43, Color("#d5ad7b"))
	draw_circle(NEST, 36, Color("#4a3026"))
	# Food on the surface
	for spot in FOOD_SPOTS:
		draw_circle(spot, 8, Color("#e6a83c"))
		draw_circle(spot + Vector2(-3, -3), 2, Color("#fff0a5"))
	# Brood
	for item in brood:
		var p: Vector2 = item.pos
		match int(item.stage):
			0:
				_draw_ellipse(p, Vector2(5, 3), Color("#fff0cf"))
			1:
				draw_circle(p, 5, Color("#f2d7a0"))
			2:
				_draw_ellipse(p, Vector2(7, 4), Color("#d9c6a1"))
	# Workers
	for ant in workers:
		_draw_ant(ant.pos, Color("#563020"), 0.72)
		if ant.carrying:
			draw_circle(ant.pos + Vector2(7, -5), 3, Color("#e6a83c"))
	# Queen and status
	_draw_ant(queen, Color("#321d1b"), 1.35)
	draw_circle(queen + Vector2(-7, -10), 4, Color("#a64b37"))
	_draw_hud()

func _draw_ant(pos: Vector2, color: Color, scale: float) -> void:
	draw_line(pos + Vector2(-5, 0) * scale, pos + Vector2(-11, -5) * scale, color, 2.0 * scale)
	draw_line(pos + Vector2(-5, 1) * scale, pos + Vector2(-11, 6) * scale, color, 2.0 * scale)
	draw_line(pos + Vector2(3, 0) * scale, pos + Vector2(9, -5) * scale, color, 2.0 * scale)
	draw_line(pos + Vector2(3, 1) * scale, pos + Vector2(9, 6) * scale, color, 2.0 * scale)
	draw_circle(pos + Vector2(-5, 0) * scale, 4.0 * scale, color)
	draw_circle(pos + Vector2(2, 0) * scale, 5.0 * scale, color)
	draw_circle(pos + Vector2(9, -1) * scale, 3.5 * scale, color)

func _draw_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	draw_set_transform(center, 0.0, radius)
	draw_circle(Vector2.ZERO, 1.0, color)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_hud() -> void:
	draw_rect(Rect2(14, 12, 340, 76), Color(0.08, 0.12, 0.10, 0.82), true)
	draw_string(ThemeDB.fallback_font, Vector2(28, 39), "ANT EMPIRE  |  DAY %d" % day, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(28, 68), "FOOD %d   WORKERS %d   BROOD %d" % [food, workers.size(), brood.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#f6e6c8"))
	if message_time > 0.0:
		draw_rect(Rect2(180, 98, 600, 38), Color(0.08, 0.12, 0.10, 0.8), true)
		draw_string(ThemeDB.fallback_font, Vector2(195, 123), message, HORIZONTAL_ALIGNMENT_LEFT, 570, 15, Color.WHITE)
	# Mobile action controls
	_draw_button(Rect2(18, 478, 285, 48), "굴 파기  [SPACE]")
	_draw_button(Rect2(337, 478, 285, 48), "알 낳기  [E]")
	_draw_button(Rect2(656, 478, 285, 48), "유충 먹이  [F]")
	draw_string(ThemeDB.fallback_font, Vector2(18, 165), "지상", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#285d35"))
	draw_string(ThemeDB.fallback_font, Vector2(18, 285), "지하 개미집", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#f5d4a6"))

func _draw_button(rect: Rect2, label: String) -> void:
	draw_rect(rect, Color("#49362b"), true)
	draw_rect(rect, Color("#d6b58b"), false, 2.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(18, 30), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color.WHITE)
