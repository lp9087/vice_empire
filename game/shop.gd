extends Control

const UI := preload("res://hud.gd")
const Economy := preload("res://economy.gd")

var game: Economy
var sheet: Panel
var heading: Label
var wallet: Label
var rows := {}
var drag_start := -1.0

func setup(state: Economy, buy: Callable) -> void:
	game = state
	hide()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color("0d0417cf")
	add_child(dim)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sheet = UI.panel(self, Rect2(0, 0, 540, 790), UI.INK, 28, UI.LINE)
	UI.panel(sheet, Rect2(229, 13, 82, 6), UI.LINE, 3)
	heading = UI.label(sheet, Rect2(24, 28, 335, 46), "", 30)
	wallet = UI.label(sheet, Rect2(25, 77, 454, 28), "", 19, UI.MINT)
	var close := UI.button(sheet, Rect2(459, 35, 56, 55), hide, UI.SURFACE, UI.LINE, 18)
	UI.icon(close, Rect2(12, 12, 32, 32), "ui/close.svg")
	for item in game.catalog.values():
		var card := UI.panel(sheet, Rect2(18, 0, 504, 114), UI.SURFACE, 18)
		var portrait := UI.icon(card, Rect2(12, 15, 84, 84), "")
		portrait.texture = UI.picture(item)
		UI.label(card, Rect2(109, 11, 221, 34), item.title, 21)
		UI.label(card, Rect2(109, 44, 225, 28), _benefit(item), 16, UI.LILAC)
		var info := UI.label(card, Rect2(109, 74, 238, 29), "", 15, UI.DIM, HORIZONTAL_ALIGNMENT_LEFT, false)
		var button := UI.button(card, Rect2(338, 21, 152, 68), buy.bind(item.id), UI.BERRY, UI.PINK, 15)
		button.add_theme_stylebox_override("disabled", UI.style(Color("1d102d"), 15, UI.LINE))
		var price := UI.label(button, Rect2(1, 0, 150, 68), "", 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		rows[item.id] = {"card": card, "info": info, "price": price, "button": button}

func _benefit(item: Dictionary) -> String:
	if item.id == "rack":
		return "+%d%% за тап" % roundi((game.data.rack_manual_multiplier - 1) * 100)
	if item.tap > 0:
		return "+" + UI.money(item.tap) + " за тап"
	return "+" + UI.money(item.rate) + "/с" + (" и заказ" if item.id == game.contract.requires else "")

func layout(area: Vector2) -> void:
	size = area
	sheet.position.y = area.y - sheet.size.y

func open(staff: bool) -> void:
	heading.text = "Найм" if staff else "Магазин"
	var y := 123
	for item in game.catalog.values():
		var card: Panel = rows[item.id].card
		card.visible = item.staff == staff
		if card.visible:
			card.position.y = y
			y += 126
	drag_start = -1
	refresh()
	show()

func refresh() -> void:
	wallet.text = "BuckMe    " + UI.money(game.balance, true)
	for id in rows:
		var row: Dictionary = rows[id]
		if not row.card.visible:
			continue
		var item: Dictionary = game.catalog[id]
		var owned: bool = id in game.owned
		var available := game.unlocked(id)
		var missing: int = item.cost - game.balance
		row.button.disabled = owned or not available or missing > 0
		row.price.text = UI.money(item.cost)
		row.price.modulate = Color.WHITE
		if owned:
			row.price.text = "В команде" if item.staff else "Куплено"
			row.price.modulate = UI.MINT
			row.info.text = "Цена  " + UI.money(item.cost)
		elif not available:
			row.info.text = "Сначала · " + game.catalog[item.requires].title
			row.price.modulate = UI.DIM
		elif missing > 0:
			row.info.text = "Не хватает " + UI.money(missing, true)
		else:
			row.info.text = "Можно нанять" if item.staff else "Можно купить"

func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	# Includes the primary touch through Godot's mouse emulation.
	var y: float = make_input_local(event).position.y
	if event.pressed:
		drag_start = y
	elif drag_start >= 0 and y - drag_start > 75:
		drag_start = -1
		hide()
		get_viewport().set_input_as_handled()
