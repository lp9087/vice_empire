extends Control

const Worker := preload("res://worker.gd")
const BOX_STACK := Vector3(146, 294, 39)

# Foot positions in the original 540 x 360 room, followed by sprite height.
const PLACES := {
	"boxes": Vector3(264, 258, 52), "hero": Vector3(210, 245, 82),
	"bench": Vector3(251, 249, 62), "toolbox": Vector3(235, 221, 16),
	"rack": Vector3(244, 191, 96), "packer": Vector3(368, 232, 82),
	"conveyor": Vector3(310, 329, 98), "jason": Vector3(179, 225, 74),
	"lucia": Vector3(313, 199, 73), "cal": Vector3(458, 242, 77),
	"kenton": Vector3(416, 273, 75), "brian": Vector3(224, 324, 76)
}

# Floor contact points relative to the sprite's bottom centre.
const FOOTPRINTS := {
	"bench": [Vector2(-38, -7), Vector2(9, -26), Vector2(38, -13), Vector2(-14, 4)],
	"packer": [Vector2(-48, -11), Vector2(7, -33), Vector2(48, -15), Vector2(-12, 4)],
	"conveyor": [Vector2(-66, -9), Vector2(30, -45), Vector2(66, -31), Vector2(-30, 5)],
	"rack": [Vector2(-19, -5), Vector2(30, -26), Vector2(53, -18), Vector2(2, 4)],
}

var sprites := {}
var pointer := Polygon2D.new()
var pulse: Tween
var working := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(540, 360)
	var room := Sprite2D.new()
	room.texture = preload("res://assets/warehouse/empty.png")
	room.position = size / 2
	room.scale = Vector2.ONE * size.x / room.texture.get_width()
	room.texture_filter = TEXTURE_FILTER_LINEAR
	add_child(room)
	pointer.polygon = PackedVector2Array([Vector2(-13,-8), Vector2(0,-2), Vector2(13,-8),
		Vector2(13,0), Vector2(0,8), Vector2(-13,0)])
	pointer.color = Color("ffefb0")
	pointer.z_index = 350
	add_child(pointer)
	var bounce := pointer.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	bounce.tween_property(pointer, "position:y", 8.0, 0.53).as_relative()
	bounce.tween_property(pointer, "position:y", -8.0, 0.53).as_relative()

func populate(game, newest := "") -> void:
	working = "bench" in game.owned
	for id in PLACES:
		if id not in ["boxes", "hero"] and id not in game.owned:
			continue
		var placement: Vector3 = PLACES[id]
		if id == "boxes" and working:
			placement = BOX_STACK
		var feet := Vector2(placement.x, placement.y)
		if id in sprites:
			if id == "boxes":
				sprites[id].position = feet
				sprites[id].scale = Vector2.ONE * placement.z / sprites[id].texture.get_height()
			continue
		var employee: bool = id in Worker.ROUTES
		var human: bool = id == "hero" or employee
		var sprite: Sprite2D = Worker.new() if employee else Sprite2D.new()
		sprite.name = id
		sprite.texture = load("res://assets/%s/%s.png" % ["staff" if human else "props", id])
		sprite.offset.y = -sprite.texture.get_height() / 2.0
		sprite.position = feet
		sprite.z_index = int(PLACES.bench.y) + 1 if id == "toolbox" else int(feet.y)
		sprite.texture_filter = TEXTURE_FILTER_LINEAR
		sprite.scale = Vector2.ONE * placement.z / sprite.texture.get_height()
		sprite.flip_h = human and feet.x > 320
		sprites[id] = sprite
		add_child(sprite)
		if id == "rack":
			_align_rack(sprite)
		if id in FOOTPRINTS:
			var shade := Polygon2D.new()
			shade.polygon = PackedVector2Array(FOOTPRINTS[id])
			shade.color = Color("16091f88")
			shade.position = feet
			shade.z_index = 1
			add_child(shade)
		if human:
			var shadow := Polygon2D.new()
			for i in 20:
				shadow.polygon = shadow.polygon + PackedVector2Array([Vector2.from_angle(i * TAU / 20) * Vector2(19, 6)])
			shadow.color = Color("1707218f")
			shadow.position = feet - Vector2(0, 3)
			shadow.z_index = 1
			add_child(shadow)
			if employee:
				sprite.start(shadow)
			var breath := sprite.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			var duration := 0.8 + 0.02 * sprites.size()
			breath.tween_property(sprite, "scale:y", sprite.scale.y * 0.979, duration)
			breath.tween_property(sprite, "scale:y", sprite.scale.y, duration)
		if id == newest:
			var arrival := sprite.create_tween().set_parallel()
			arrival.tween_property(sprite, "modulate:a", 1.0, 0.25).from(0.0)
			if not employee:
				arrival.tween_property(sprite, "position", feet, 0.42).from(
					feet + Vector2(0, -22)).set_trans(Tween.TRANS_BOUNCE)
	pointer.position = Vector2(PLACES.boxes.x, PLACES.boxes.y - PLACES.boxes.z - 22)
	pointer.visible = not working

func _align_rack(rack: Sprite2D) -> void:
	# Anchor the nearest upright (x=72 after mirroring). The shelf rises
	# 1:6 in the PNG and the left wall rises 5:12. Keep uprights vertical.
	rack.flip_h = true
	rack.offset.x = rack.texture.get_width() * 0.5 - 72
	var basis := rack.transform
	basis.x.y = -0.25 * basis.x.x
	rack.transform = basis

func pack() -> void:
	if pulse and pulse.is_valid():
		pulse.kill()
	var hero: Sprite2D = sprites.hero
	var target: Sprite2D = sprites.bench if working else sprites.boxes
	var y: float = PLACES[target.name].y
	pulse = create_tween().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(hero, "rotation", 0.10, 0.075)
	pulse.parallel().tween_property(target, "position:y", y - 4.0, 0.075)
	pulse.tween_property(hero, "rotation", 0.0, 0.14)
	pulse.parallel().tween_property(target, "position:y", y, 0.14)
	if working:
		var parcel := Sprite2D.new()
		parcel.texture = sprites.boxes.texture
		parcel.z_index = target.z_index + 2
		parcel.scale = Vector2.ONE * 0.068
		parcel.position = target.position + Vector2(5, -34)
		add_child(parcel)
		var dispatch := parcel.create_tween()
		dispatch.tween_property(parcel, "position", Vector2(27, -14), 0.32).as_relative()
		dispatch.parallel().tween_property(parcel, "modulate:a", 0.0, 0.23).set_delay(0.09)
		dispatch.tween_callback(parcel.queue_free)
