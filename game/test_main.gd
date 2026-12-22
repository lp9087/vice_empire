extends SceneTree

const Economy := preload("res://economy.gd")
const TEST_SAVE := "user://vice_ui_test.json"
var main

func _initialize() -> void:
	call_deferred("_test")

func _mouse(point: Vector2, down: bool, device := 0) -> void:
	var event := InputEventMouseButton.new()
	event.device = device
	event.position = main.board.get_global_transform() * point
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	root.push_input(event, true)

func _click(point: Vector2, device := 0) -> void:
	_mouse(point, true, device)
	_mouse(point, false, device)

func _test() -> void:
	var screen := Vector2i(540, 1200 if "--tall" in OS.get_cmdline_user_args() else 960)
	root.size = screen
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(TEST_SAVE)
	main = load("res://Main.tscn").instantiate()
	main.game = Economy.new(TEST_SAVE)
	root.add_child(main)
	await process_frame
	await process_frame
	var h: float = main.board.size.y
	print("Viewport ", root.size, ", board ", main.board.size)
	_run_checks(h, screen)
	await create_timer(0.35).timeout
	quit(0 if passed else 1)

var passed := false

func _run_checks(h: float, screen: Vector2i) -> void:
	assert(is_equal_approx(h, screen.y) and h >= 959 and main.room.position.y >= main.header.position.y + 221)
	assert(main.room.position.y + 360 <= main.goal.position.y)
	assert(main.goal.position.y + 126 <= main.dock.position.y)
	var touch := InputEventScreenTouch.new()
	touch.position = main.room.position + Vector2(270, 245)
	touch.pressed = true
	root.push_input(touch, true)
	_click(touch.position, InputEvent.DEVICE_ID_EMULATION)
	assert(main.game.balance == 100)
	_click(Vector2(490, main.header.position.y + 40))
	assert(not main.game.sound_on)
	for i in 49:
		_click(Vector2(270, h - 100))
	assert(main.game.balance == 5000)
	_click(Vector2(68, h - 95))
	assert(main.shop.visible)
	_click(Vector2(270, h - 300))
	assert(main.game.balance == 5000)
	_click(Vector2(440, h - 610))
	assert(main.game.balance == 0 and not main.shop.visible and main.room.working)
	var stack: Sprite2D = main.room.sprites.boxes
	var doorway := Rect2(93, 164, 44, 90)
	assert(not (stack.transform * stack.get_rect()).intersects(doorway))
	_click(Vector2(270, h - 100))
	assert(main.game.balance == 300)
	_click(Vector2(450, h - 95))
	assert(main.shop.visible and main.shop.rows.jason.card.visible)
	_click(Vector2(483, h - 730))
	assert(not main.shop.visible)
	_click(main.goal.position + Vector2(225, 77))
	assert(main.shop.visible)
	_mouse(Vector2(250, h - 740), true)
	_mouse(Vector2(250, h - 575), false)
	assert(not main.shop.visible)
	_click(Vector2(68, h - 95))
	assert(main.shop.visible)
	main.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(not main.shop.visible and main.game.balance == 300)
	print("OK: single touch, audio toggle, 50 taps, purchase, panel, close, swipe, back")
	main.game.balance = 30000000
	for id in main.game.catalog:
		if id == "bench":
			continue
		main.shop.open(main.game.catalog[id].staff)
		main._buy(id)
	assert(main.room.sprites.size() == 12 and main.game.per_second == 70900)
	var props: Dictionary = main.room.sprites
	var desk_width: float = props.bench.get_rect().size.x * props.bench.scale.x
	var machine_width: float = props.packer.get_rect().size.x * props.packer.scale.x
	var belt_width: float = props.conveyor.get_rect().size.x * props.conveyor.scale.x
	assert(desk_width < machine_width and machine_width < belt_width)
	assert(belt_width > desk_width * 1.6)
	print("OK: desk, packer and conveyor widths %.1f, %.1f, %.1f" % [desk_width, machine_width, belt_width])
	var rack: Sprite2D = main.room.sprites.rack
	var shelf := rack.transform.basis_xform(Vector2(180, -30))
	assert(rack.flip_h and is_zero_approx(rack.transform.y.x))
	assert(absf(shelf.y / shelf.x + 5.0 / 12.0) < 0.01)
	print("OK: vertical rack posts, shelf parallel to left wall")
	for child in main.room.get_children():
		assert(child.z_index < main.EFFECTS_Z)
	assert(main.EFFECTS_Z < main.shop.z_index)
	print("OK: modal covers the warehouse and floating text")
	assert(main.goal_id == "local_heat" and not main.game.accepted)
	_click(main.goal.position + Vector2(225, 77))
	assert(main.game.accepted)
	var balance: int = main.game.balance
	for row in main.game.data.staff:
		var worker = main.room.sprites[row[0]]
		var carrying := false
		var returning := false
		var trips := 0
		for frame in 480:
			worker._process(1.0 / 30)
			assert(worker.z_index == roundi(worker.shadow.position.y + 3))
			assert(worker.position.x > doorway.end.x + 15)
			for station in main.room.FOOTPRINTS:
				var feet := Vector2(worker.position.x, worker.shadow.position.y + 3)
				assert(not Geometry2D.is_point_in_polygon(feet - props[station].position,
					PackedVector2Array(main.room.FOOTPRINTS[station])))
			if row[0] == "kenton" and worker.parcel.visible and worker.parcel.position.x < 375:
				assert(worker.parcel.z_index > props.conveyor.z_index)
			if worker.position.distance_to(worker.home) > 10:
				if worker.parcel.visible:
					carrying = true
				elif carrying:
					returning = true
			elif returning:
				trips += 1
				carrying = false
				returning = false
		assert(trips >= 2)
	assert(main.game.balance == balance and main.game.contract_taps == 0)
	print("OK: door clear, all five carry and return without affecting the order")
	for i in 199:
		main.game.tap()
	_click(Vector2(270, h - 100))
	assert(main.game.paid and main.goal.disabled)
	main.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var saved := Economy.new(TEST_SAVE)
	assert(saved.balance == main.game.balance and saved.paid)
	print("OK: full warehouse, contract accepted, paid and saved")
	main.free()
	DirAccess.remove_absolute(TEST_SAVE)
	passed = true
