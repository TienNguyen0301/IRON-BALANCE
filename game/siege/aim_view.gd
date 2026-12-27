extends Node3D
## Duong ngam khi keo HAT: vong cung cham sang tu san toi cho roi, vong tron tam nga, cham cho tung ten,
## va so ten se nga.

const ARC := 16
const MAX := ARC + 24

var tint := Color(1.0, 0.70, 0.28)
var _dots: MultiMesh
var _ring: MeshInstance3D
var _look: ShaderMaterial
var _count: Label3D
var _time := 0.0


func _init() -> void:
	_dots = MultiMesh.new()
	_dots.transform_format = MultiMesh.TRANSFORM_3D
	_dots.use_colors = true
	var glow := GradientTexture2D.new()
	glow.gradient = Gradient.new()
	glow.gradient.set_color(0, Color.WHITE)
	glow.gradient.set_color(1, Color(1, 1, 1, 0))
	glow.gradient.add_point(0.55, Color.WHITE)
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = glow
	m.no_depth_test = true
	m.disable_fog = true
	m.render_priority = 6
	var q := QuadMesh.new()
	q.material = m
	_dots.mesh = q
	_dots.instance_count = MAX
	var n := MultiMeshInstance3D.new()
	n.multimesh = _dots
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-20, -5, -40), Vector3(40, 30, 60))
	add_child(n)
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/siege/aim.gdshader")
	_look.render_priority = 5
	var p := PlaneMesh.new()
	p.size = Vector2.ONE
	p.material = _look
	_ring = MeshInstance3D.new()
	_ring.mesh = p
	add_child(_ring)
	_count = Label3D.new()
	_count.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_count.no_depth_test = true
	_count.font_size = 130
	_count.outline_size = 40
	_count.pixel_size = 0.0065
	_count.render_priority = 14
	_count.outline_render_priority = 13
	_count.outline_modulate = Color(0.1, 0.07, 0.06)
	add_child(_count)
	visible = false


## `spots`: cho roi cua tung ten, `mid`: tam, `size`: be rong va dai cua vung nga.
func show_at(from: Vector3, mid: Vector3, spots: PackedVector3Array, size: Vector2, hits: int, cam: Basis, delta: float) -> void:
	visible = true
	_time += delta
	var ink := tint if hits > 0 else Color(0.92, 0.88, 0.82)
	var high := height(from.distance_to(mid))
	for i in ARC:
		var k := fmod((i + fmod(_time * 3.0, 1.0)) / ARC, 1.0)
		var at := from.lerp(mid, k) + Vector3(0, high * 4.0 * k * (1.0 - k), 0)
		_dots.set_instance_transform(i, Transform3D(cam.scaled(Vector3.ONE * (0.30 + 0.20 * k)), at))
		_dots.set_instance_color(i, Color(1, 0.96, 0.86, 0.6 + 0.4 * k))
	for i in range(ARC, MAX):
		var on := i - ARC < spots.size()
		_dots.set_instance_transform(i, Transform3D(cam.scaled(Vector3.ONE * (0.26 if on else 0.0001)), spots[i - ARC] if on else mid))
		_dots.set_instance_color(i, Color(1, 0.96, 0.86, 0.9))
	_ring.position = mid + Vector3(0, 0.03, 0)
	_ring.scale = Vector3(size.x, 1.0, size.y)
	_look.set_shader_parameter("tint", ink)
	_look.set_shader_parameter("size", size)
	_count.text = "TRÚNG %d" % hits if hits > 0 else ""
	_count.modulate = tint
	_count.position = mid + Vector3(0, 0.6, -size.y * 0.5 - 0.5)


static func height(dist: float) -> float:
	return 2.2 + 0.32 * dist
