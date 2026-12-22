extends Control

const UI := preload("res://hud.gd")
const Economy := preload("res://economy.gd")
const Warehouse := preload("res://warehouse.gd")
const Shop := preload("res://shop.gd")
const CENTER := HORIZONTAL_ALIGNMENT_CENTER
const RIGHT := HORIZONTAL_ALIGNMENT_RIGHT
# The room sorts sprites by foot position and uses layer 350 for the pointer.
const EFFECTS_Z := 400

var game: Economy
var board := Control.new()
var header := Control.new()
var room := Warehouse.new()
var dock := Control.new()
var shop := Shop.new()
var sound := AudioStreamPlayer.new()
var sound_icon: TextureRect
var cash: Label
var rate: Label
var crew_count: Label
var tap_button: Button
var tap_label: Label
var shop_badge: Panel
var staff_badge: Panel
var goal: Button
var goal_image: TextureRect
var goal_title: Label
var goal_detail: Label
var goal_progress: Panel
var goal_arrow: TextureRect
var goal_id := ""
var warning: Label
var backgrounded := false
var last_balance := -1

func _ready() -> void:
	if game == null:
		game = Economy.new()
	var bg := TextureRect.new()
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.colors = PackedColorArray([Color("251331"), Color("100d1c"), Color("100d1c"), Color("241031")])
	gradient.gradient.offsets = PackedFloat32Array([0, 0.24, 0.62, 1])
	gradient.fill_to = Vector2.DOWN
	bg.texture = gradient
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(board)
	board.add_child(header)
	board.add_child(room)
	board.add_child(dock)
	room.populate(game)
	_build_header()
	_build_dock()
	add_child(sound)
	sound.stream = preload("res://assets/audio/tap.wav")
	sound.max_polyphony = 3
	board.add_child(shop)
	shop.z_index = EFFECTS_Z + 1
	shop.setup(game, _buy)
	warning = UI.label(board, Rect2(0, 0, 540, 28), "Не удалось сохранить игру", 17, UI.PINK, CENTER)
	warning.z_index = EFFECTS_Z + 2
	resized.connect(_layout)
	_layout()
	_refresh()

func _layout() -> void:
	var safe := Rect2(Vector2.ZERO, size)
	if OS.has_feature("mobile"):
		var screen_rect := Rect2(DisplayServer.get_display_safe_area())
		safe = safe.intersection(get_screen_transform().affine_inverse() * screen_rect)
	var factor := minf(safe.size.x / 540.0, safe.size.y / 960.0)
	if factor <= 0:
		return
	board.scale = Vector2.ONE * factor
	board.size = Vector2(540, safe.size.y / factor)
	board.position = safe.position + Vector2((safe.size.x - 540 * factor) / 2, 0)
	var extra := board.size.y - 960
	header.position.y = round(extra * 0.12)
	room.position.y = round(247 + extra * 0.50)
	goal.position.y = round(641 + extra * 0.80)
	dock.position.y = board.size.y - 159
	warning.position.y = board.size.y - 29
	shop.layout(board.size)

func _build_header() -> void:
	var brand := UI.icon(header, Rect2(213, 5, 114, 76), "branding/vice_empire_logo.png")
	brand.texture_filter = TEXTURE_FILTER_NEAREST_WITH_MIPMAPS

	var toggle := UI.button(header, Rect2(461, 15, 54, 51), _toggle_sound, UI.SURFACE, UI.LINE, 17)
	sound_icon = UI.icon(toggle, Rect2(12, 10, 30, 30), "")
	var wallet := UI.panel(header, Rect2(23, 87, 494, 134), UI.INK, 23, Color("974ccb"))
	wallet.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var surface := ColorRect.new()
	surface.material = ShaderMaterial.new()
	surface.material.shader = preload("res://wallet.gdshader")
	UI.place(wallet, surface, Rect2(0, 0, 494, 134))
	var logo := UI.icon(wallet, Rect2(18, 12, 117, 39), "ui/buckme.png")
	var mask := Shader.new()
	mask.code = "shader_type canvas_item; void fragment(){COLOR=vec4(1.,1.,1.,smoothstep(0.25,0.93,texture(TEXTURE,UV).g));}"
	logo.material = ShaderMaterial.new()
	logo.material.shader = mask
	cash = UI.label(wallet, Rect2(20, 51, 322, 69), "", 48)
	UI.label(wallet, Rect2(323, 30, 146, 27), "ДОХОД", 15, Color("e2beff"), RIGHT)
	rate = UI.label(wallet, Rect2(307, 56, 164, 54), "", 27, UI.MINT, RIGHT)

	UI.panel(room, Rect2(24, 7, 10, 10), UI.MINT, 5)
	UI.label(room, Rect2(40, -4, 182, 31), "Склад Palmer Fishing", 15, UI.DIM)
	UI.icon(room, Rect2(436, 0, 25, 25), "ui/crew.svg", UI.LILAC)
	crew_count = UI.label(room, Rect2(462, -4, 54, 31), "", 17, UI.DIM, RIGHT)

func _build_dock() -> void:
	goal = UI.button(board, Rect2(23, 641, 494, 126), _open_goal, Color("2c1840"), Color("71418c"), 22)
	UI.panel(goal, Rect2(15, 15, 96, 96), UI.INK, 15)
	goal_image = UI.icon(goal, Rect2(22, 22, 82, 82), "")
	goal_title = UI.label(goal, Rect2(131, 15, 318, 37), "", 23)
	goal_detail = UI.label(goal, Rect2(131, 52, 330, 30), "", 17, UI.DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
	UI.panel(goal, Rect2(131, 93, 310, 10), Color("140b22"), 5)
	goal_progress = UI.panel(goal, Rect2(131, 93, 1, 10), UI.MINT, 5)
	goal_arrow = UI.icon(goal, Rect2(451, 47, 28, 32), "ui/arrow.svg", UI.LILAC)

	shop_badge = _side_button(23, "shop", "Магазин", false)
	staff_badge = _side_button(405, "crew", "Найм", true)
	tap_button = UI.button(dock, Rect2(151, 0, 238, 120), Callable(), UI.BERRY, Color("ff70c4"), 24)
	var glow := tap_button.get_theme_stylebox("normal") as StyleBoxFlat
	glow.shadow_color = Color("ed008c55")
	glow.shadow_size = 17
	glow.shadow_offset = Vector2(0, 5)
	UI.icon(tap_button, Rect2(23, 24, 37, 37), "ui/box.svg")
	UI.label(tap_button, Rect2(65, 20, 158, 44), "Упаковать", 26)
	tap_label = UI.label(tap_button, Rect2(0, 64, 238, 36), "", 21, Color.WHITE, CENTER)

func _side_button(x: int, icon: String, title: String, staff: bool) -> Panel:
	var b := UI.button(dock, Rect2(x, 0, 112, 120), shop.open.bind(staff), UI.SURFACE, UI.LINE, 22)
	UI.icon(b, Rect2(32, 18, 48, 48), "ui/" + icon + ".svg", UI.LILAC)
	UI.label(b, Rect2(0, 70, 112, 34), title, 18, Color.WHITE, CENTER)
	return UI.panel(b, Rect2(96, -3, 19, 19), UI.MINT, 10, UI.INK)

func _process(delta: float) -> void:
	if backgrounded:
		return
	game.accrue(delta)
	if last_balance != game.balance:
		_refresh_balance()

func _refresh() -> void:
	rate.text = "+" + UI.money(game.per_second) + "/с"
	tap_label.text = "+" + UI.money(game.tap_value) + " за тап"
	var count := 0
	var total := 0
	for item in game.catalog.values():
		if item.staff:
			total += 1
			if item.id in game.owned:
				count += 1
	crew_count.text = "%d / %d" % [count, total]
	sound_icon.texture = preload("res://assets/ui/sound.svg") if game.sound_on else preload("res://assets/ui/mute.svg")
	goal_id = ""
	if game.contract.requires in game.owned and not game.paid:
		goal_id = game.contract.id
		goal_image.texture = preload("res://assets/ui/box.svg")
		goal_title.text = "Local Heat   +" + UI.money(int(game.contract.reward) * 100)
	else:
		for id in ["bench", "toolbox", "jason", "rack", "lucia", "packer", "conveyor", "cal", "kenton", "brian"]:
			if id not in game.owned:
				goal_id = id
				var item: Dictionary = game.catalog[id]
				goal_image.texture = UI.picture(item)
				goal_title.text = ("Нанять  ·  " if item.staff else "Купить  ·  ") + item.title
				break
		if goal_id.is_empty():
			goal_image.texture = preload("res://assets/ui/crew.svg")
			goal_title.text = "Склад укомплектован"
			goal_detail.text = "Все улучшения установлены"
	goal.disabled = goal_id.is_empty() or (goal_id == game.contract.id and game.accepted)
	goal_arrow.visible = not goal.disabled
	_refresh_balance()

func _refresh_balance() -> void:
	last_balance = game.balance
	cash.text = UI.money(game.balance)
	var px := 48
	while cash.get_theme_font("font").get_string_size(cash.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > 297 and px > 18:
		px -= 2
	cash.add_theme_font_size_override("font_size", px)
	warning.visible = game.save_failed
	shop_badge.visible = false
	staff_badge.visible = false
	for item in game.catalog.values():
		if item.id not in game.owned and game.unlocked(item.id) and item.cost <= game.balance:
			var badge := staff_badge if item.staff else shop_badge
			badge.visible = true
	var progress := 1.0
	if goal_id == game.contract.id:
		var order := game.contract
		if game.accepted:
			goal_detail.text = "%d / %d посылок   ·   %d / %d тапов" % [
				game.parcels(), order.orders, game.contract_taps % int(order.taps_per_order), order.taps_per_order]
			progress = game.contract_taps / float(order.orders * order.taps_per_order)
		else:
			goal_detail.text = "Принять заказ на %d посылок" % order.orders
	elif not goal_id.is_empty():
		var cost: int = game.catalog[goal_id].cost
		progress = minf(1, float(game.balance) / cost)
		goal_detail.text = UI.money(game.balance) + "  /  " + UI.money(cost) if progress < 1 else "Доступно за " + UI.money(cost)
	goal_progress.visible = progress > 0
	goal_progress.size.x = 310 * progress
	if shop.visible:
		shop.refresh()

func _open_goal() -> void:
	if goal_id == game.contract.id:
		game.accept_contract()
		_refresh()
	elif not goal_id.is_empty():
		shop.open(game.catalog[goal_id].staff)

func _buy(id: String) -> void:
	if not shop.visible or not game.buy(id):
		return
	shop.hide()
	room.populate(game, id)
	_refresh()
	_float_text(game.catalog[id].title, room.position + Vector2(270, 155), UI.LILAC)

func _toggle_sound() -> void:
	game.sound_on = not game.sound_on
	if not game.sound_on:
		sound.stop()
	game.save()
	_refresh()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if shop.visible:
			shop.hide()
			get_viewport().set_input_as_handled()
		return
	if shop.visible or backgrounded:
		return
	if event is InputEventMouseButton:
		if event.device == InputEvent.DEVICE_ID_EMULATION or event.button_index != MOUSE_BUTTON_LEFT:
			return
	elif not event is InputEventScreenTouch:
		return
	if not event.pressed:
		return
	var point: Vector2 = board.get_global_transform().affine_inverse() * event.position
	if tap_button.get_rect().has_point(point - dock.position):
		_tap(room.position + Vector2(randf_range(242, 304), 183))
	elif room.get_rect().has_point(point):
		_tap(point)

func _tap(point: Vector2) -> void:
	var was_paid := game.paid
	game.tap()
	room.pack()
	if game.sound_on:
		sound.play(0.0)
	_float_text("+" + UI.money(game.tap_value), point, UI.MINT)
	if not was_paid and game.paid:
		_refresh()
		_float_text("BuckMe   +" + UI.money(int(game.contract.reward) * 100), room.position + Vector2(270, 94), UI.MINT, 2.4)
	else:
		_refresh_balance()

func _float_text(value: String, point: Vector2, color: Color, duration := 0.75) -> void:
	var w := 360 if value.length() > 5 else 110
	var start := Vector2(clampf(point.x - w / 2.0, 0, 540 - w), point.y - 46)
	var bubble := UI.label(board, Rect2(start, Vector2(w, 46)), value, 30, color, CENTER)
	bubble.z_index = EFFECTS_Z
	bubble.add_theme_constant_override("outline_size", 8)
	bubble.add_theme_color_override("font_outline_color", UI.INK)
	var tween := bubble.create_tween()
	tween.tween_property(bubble, "position:y", start.y - 70, duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(bubble, "modulate:a", 0.0, duration * 0.45).set_delay(duration * 0.55)
	tween.tween_callback(bubble.queue_free)

func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			backgrounded = true
			game.save()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			backgrounded = false
			_layout()
		NOTIFICATION_WM_CLOSE_REQUEST:
			game.save()
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if shop.visible:
				shop.hide()
			else:
				game.save()
				get_tree().quit()

func _exit_tree() -> void:
	if game:
		game.save()
