extends Control

const UI := preload("res://hud.gd")

var panel := Control.new()
var logo: TextureRect
var room: TextureRect
var play: Button

func _ready() -> void:
	add_child(panel)
	room = UI.icon(panel, Rect2(0, 0, 540, 360), "warehouse/empty.png")
	logo = UI.icon(panel, Rect2(42, 0, 456, 304), "branding/vice_empire_logo.png")
	logo.texture_filter = TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	play = UI.button(panel, Rect2(88, 0, 364, 84), _start, UI.BERRY, Color("ff70c4"), 24)
	var caption := "Продолжить" if FileAccess.file_exists("user://save.json") else "Играть"
	UI.label(play, Rect2(0, 0, 364, 84), caption, 28, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	resized.connect(_layout)
	_layout()

func _layout() -> void:
	var safe := Rect2(Vector2.ZERO, size)
	if OS.has_feature("mobile"):
		safe = safe.intersection(get_screen_transform().affine_inverse() * Rect2(DisplayServer.get_display_safe_area()))
	var factor := minf(safe.size.x / 540, safe.size.y / 960)
	if factor <= 0:
		return
	panel.scale = Vector2.ONE * factor
	panel.position = safe.get_center() - Vector2(270, 480) * factor
	logo.position.y = 68
	room.position.y = 384
	play.position.y = 796

func _start() -> void:
	get_tree().change_scene_to_file("res://Main.tscn")
