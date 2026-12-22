extends RefCounted

const MINT := Color("44f39d")
const PINK := Color("ff3299")
const LILAC := Color("d990ff")
const DIM := Color("c4b3d5")
const INK := Color("1b0e29")
const BERRY := Color("ed008c")
const SURFACE := Color("29173d")
const LINE := Color("56356d")

static func place(parent: Node, child: Control, rect: Rect2) -> void:
	child.mouse_filter = Control.MOUSE_FILTER_IGNORE
	child.position = rect.position
	child.size = rect.size
	parent.add_child(child)

static func style(fill: Color, radius: int, border := Color.TRANSPARENT) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	if border.a > 0:
		box.set_border_width_all(2)
		box.border_color = border
	box.set_content_margin_all(0)
	return box

static func panel(parent: Node, rect: Rect2, fill: Color, radius := 16, border := Color.TRANSPARENT) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", style(fill, radius, border))
	place(parent, p, rect)
	return p

static func button(parent: Node, rect: Rect2, action: Callable, fill := SURFACE, border := LINE, radius := 18) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for state in ["normal", "hover", "pressed", "disabled"]:
		var color := fill
		if state == "hover":
			color = fill.lightened(0.08)
		if state == "pressed":
			color = fill.darkened(0.22)
		var box := style(color, radius, border)
		if fill.a > 0 and state != "pressed":
			box.shadow_color = fill.darkened(0.48)
			box.shadow_size = 1
			box.shadow_offset = Vector2(0, 4)
		b.add_theme_stylebox_override(state, box)
	if action.is_valid():
		b.pressed.connect(action)
	place(parent, b, rect)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	return b

static func label(parent: Node, rect: Rect2, value: String, px: int, color := Color.WHITE,
		align := HORIZONTAL_ALIGNMENT_LEFT, bold := true) -> Label:
	var l := Label.new()
	l.text = value
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.horizontal_alignment = align
	l.clip_text = true
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", color)
	if bold:
		var font := FontVariation.new()
		font.base_font = ThemeDB.fallback_font
		font.variation_embolden = 0.75
		l.add_theme_font_override("font", font)
	place(parent, l, rect)
	return l

static func icon(parent: Node, rect: Rect2, path: String, tint := Color.WHITE) -> TextureRect:
	var img := TextureRect.new()
	img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	img.modulate = tint
	if not path.is_empty():
		img.texture = load("res://assets/" + path)
	place(parent, img, rect)
	return img

static func money(cents: int, precision := false) -> String:
	@warning_ignore("integer_division")
	var whole := str(cents / 100)
	var split := whole.length() - 3
	while split > 0:
		whole = whole.insert(split, " ")
		split -= 3
	return "$" + whole + (".%02d" % (cents % 100) if precision and cents % 100 else "")

static func picture(item: Dictionary) -> Texture2D:
	var folder := "portraits" if item.staff else "props"
	return load("res://assets/%s/%s.png" % [folder, item.id])
