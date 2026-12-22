extends Sprite2D

# End of the loaded walk, pickup, delivery, pause and receiving prop.
const ROUTES := {
	"jason":  [Vector2(156, 256), Vector2(230, 173), Vector2(146, 259), 1.6, "boxes"],
	"lucia":  [Vector2(303, 227), Vector2(280, 161), Vector2(348, 191), 2.3, "packer"],
	"cal":    [Vector2(477, 235), Vector2(402, 195), Vector2(483, 218), 3.2, ""],
	"kenton": [Vector2(389, 284), Vector2(384, 195), Vector2(365, 264), 1.9, "conveyor"],
	"brian":  [Vector2(185, 313), Vector2(262, 292), Vector2(155, 268), 3.8, "boxes"],
}

var home: Vector2
var destination: Vector2
var pickup: Vector2
var delivery: Vector2
var delivery_z: int
var shadow: Polygon2D
var parcel := Node2D.new()
var legs: Array[Sprite2D] = []
var elapsed := 0.0
var walk_time: float

func start(floor_shadow: Polygon2D) -> void:
	home = position
	shadow = floor_shadow
	get_parent().add_child(parcel)
	parcel.draw.connect(_draw_parcel)
	parcel.hide()
	_split_legs()
	_next_route()
	elapsed = -0.5 - ROUTES.keys().find(String(name)) * 0.63
	_pose(home, 0.0, 0.0, pickup.x < home.x)

func _next_route() -> void:
	var route: Array = ROUTES[String(name)]
	destination = route[0]
	pickup = route[1]
	delivery = route[2]
	var props: Dictionary = get_parent().sprites
	var target: String = route[4]
	delivery_z = props[target].z_index if target in props else 0
	if not props.has("rack"):
		if name == &"jason":
			pickup = Vector2(222, 214)
		if name == &"lucia":
			pickup = Vector2(279, 209)
	if not props.has("packer"):
		if name == &"lucia":
			destination = Vector2(401, 221)
			delivery = Vector2(426, 221)
		elif name == &"cal" or name == &"kenton":
			pickup.y = 241
	if not props.has("conveyor"):
		if name == &"kenton":
			delivery.y = 287
		if name == &"brian":
			pickup.y = 299
	walk_time = maxf(0.85, home.distance_to(destination) / 39.0)

# Keep the original pose at rest. Swing the two lower legs about the knees
# during a step, with a small overlap hidden beneath the torso.
func _split_legs() -> void:
	var w := texture.get_width()
	var h := texture.get_height()
	var knee := roundi(h * 0.70)
	region_enabled = true
	region_rect = Rect2(0, 0, w, knee + 6)
	offset.y = -h + region_rect.size.y / 2
	for side in 2:
		var leg := Sprite2D.new()
		leg.texture = texture
		leg.region_enabled = true
		leg.region_rect = Rect2(side * w * 0.5, knee, w * 0.5, h - knee)
		leg.position = Vector2((side - 0.5) * w * 0.5, knee - h)
		leg.offset.y = (h - knee) * 0.5
		leg.show_behind_parent = true
		add_child(leg)
		legs.append(leg)

func _pose(ground: Vector2, stride: float, lean: float, left: bool) -> void:
	flip_h = left
	var facing := -1.0 if left else 1.0
	position = ground - Vector2(0, absf(stride) * 1.6)
	z_index = roundi(ground.y)
	shadow.position = ground - Vector2(0, 3)
	rotation = facing * lean
	for i in 2:
		var leg := legs[i]
		var side := 1.0 if i == 1 else -1.0
		leg.flip_h = left
		leg.position.x = facing * side * texture.get_width() * 0.25
		leg.rotation = facing * side * stride * 0.18 - rotation
	parcel.position = position + Vector2(facing * 12, -32)
	parcel.z_index = z_index + 1

func _walk(t: float, origin: Vector2, target: Vector2) -> void:
	var steps := roundi(walk_time * 2.0)
	var stride := sin(t * TAU * steps)
	_pose(origin.lerp(target, t), stride, 0.035 * sin(PI * t), target.x < origin.x)

func _process(delta: float) -> void:
	elapsed += delta
	const HANDLE := 0.65
	var t := elapsed
	parcel.visible = t >= 0 and t < HANDLE * 2 + walk_time
	if t < 0:
		_pose(home, 0, 0, pickup.x < home.x)
		return
	if t < HANDLE:
		var p := smoothstep(0.0, HANDLE, t)
		_pose(home, 0, 0.12 * sin(p * PI), pickup.x < home.x)
		parcel.position = pickup.lerp(parcel.position, p)
		parcel.modulate.a = minf(1, p * 4)
		return
	t -= HANDLE
	parcel.modulate.a = 1
	if t < walk_time:
		_walk(t / walk_time, home, destination)
		# Carry the box across the body when turning away from the pickup.
		parcel.position.x = lerpf(position.x + signf(pickup.x - home.x) * 12,
			parcel.position.x, smoothstep(0, 0.22, t))
		return
	t -= walk_time
	if t < HANDLE:
		var p := smoothstep(0.0, HANDLE, t)
		_pose(destination, 0, 0.14 * sin(p * PI), delivery.x < destination.x)
		parcel.position.x = position.x + signf(destination.x - home.x) * 12
		parcel.position = parcel.position.lerp(delivery, p)
		parcel.modulate.a = minf(1, (1 - p) * 4)
		parcel.z_index = maxi(z_index, delivery_z) + 1
		return
	t -= HANDLE
	if t < walk_time:
		_walk(t / walk_time, destination, home)
	else:
		elapsed = -ROUTES[String(name)][3]
		_next_route()
		_pose(home, 0, 0, pickup.x < home.x)

func _draw_parcel() -> void:
	var top := Vector2(0, -11)
	var left := Vector2(-12, -6)
	var right := Vector2(12, -6)
	var middle := Vector2(0, -1)
	var down := Vector2(0, 13)
	parcel.draw_colored_polygon([left, top, right, middle], Color("ffc479"))
	parcel.draw_colored_polygon([left, middle, middle + down, left + down], Color("d37943"))
	parcel.draw_colored_polygon([middle, right, right + down, middle + down], Color("99412e"))
	parcel.draw_polyline([left, top, right, right + down, middle + down, left + down, left], Color("441933"), 1.4)
	parcel.draw_polyline([Vector2(-6, -8), Vector2(6, -3), Vector2(6, 1)], Color("ffe6ae"), 3)
	parcel.draw_rect(Rect2(-9, 0, 6, 4), Color("fff0d9"))
