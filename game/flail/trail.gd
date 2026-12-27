extends MeshInstance3D
## Vet sang keo theo dau bua: dai phang nam ngang, cang nhanh cang dai va cang nong.

const KEEP := 0.20                       ## giay

var wide := 0.8
var tones: Array = [Color(0.45, 0.70, 0.85), Color(1.0, 0.42, 0.08)]      ## luc cham, luc nong
var _mesh := ImmediateMesh.new()
var _points: Array = []                  ## [cho, tuoi, do nong]


func _init() -> void:
	mesh = _mesh
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-20, -5, -130), Vector3(40, 20, 160))
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	material_override = m


## `heat`: 0 = khong ve, 1 = nong nhat.
func feed(at: Vector3, heat: float, delta: float) -> void:
	for p: Array in _points:
		p[1] += delta
	while not _points.is_empty() and _points[0][1] > KEEP:
		_points.pop_front()
	if delta > 0.0:
		_points.append([at, 0.0, heat])
	_mesh.clear_surfaces()
	if _points.size() < 3:
		return
	_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _points.size():
		var here: Vector3 = _points[i][0]
		var dir: Vector3 = (_points[mini(i + 1, _points.size() - 1)][0] - _points[maxi(i - 1, 0)][0])
		dir.y = 0.0
		var side := dir.normalized().cross(Vector3.UP) if dir.length() > 0.001 else Vector3.RIGHT
		var k := 1.0 - float(_points[i][1]) / KEEP
		var h: float = _points[i][2]
		var ink: Color = (tones[0] as Color).lerp(tones[1], clampf(h * 1.8 - 0.7, 0.0, 1.0))
		ink.a = k * k * clampf(h, 0.0, 1.0) * 0.75
		_mesh.surface_set_color(ink)
		_mesh.surface_add_vertex(here + side * wide * (0.35 + 0.65 * k))
		_mesh.surface_set_color(Color(ink, ink.a * 0.35))
		_mesh.surface_add_vertex(here - side * wide * (0.35 + 0.65 * k))
	_mesh.surface_end()
