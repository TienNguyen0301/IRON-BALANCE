extends RefCounted
## Gop hinh cho nhe may. Khong dat class_name.
## add() + flush(): do trang tri giong nhau ve chung mot lan, khong tao node cho tung cai.
## fuse(): mon do xep tu nhieu khoi mau tron thanh mot luoi, van la mot node nen di chuyen, an hien nhu cu.

const LONG := 11.0                       ## moi doan duong dai chung nay gom rieng, de doan ngoai khung hinh khong phai ve
const PAINT := preload("res://game/flail/batch.gdshader")

static var _parts := {}                  ## duong dan model -> [[luoi, cho dat trong model], ...]
static var _fused := {}                  ## ten mon do -> [luoi, co do bong]
static var _ink: ShaderMaterial

var _piles := {}                         ## [luoi, vat lieu, doan] -> cac cho dat


## Cac luoi trong mot tep model, giu lai de lan sau vao tran khoi mo tep.
static func parts(path: String) -> Array:
	if not _parts.has(path):
		var n: Node3D = (load("res://assets/models/%s.glb" % path) as PackedScene).instantiate()
		var out := []
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			out.append([m.mesh, _from(m, n)])
		n.free()
		_parts[path] = out
	return _parts[path]


## `ink` lam mat: nhan vat lieu goc cua luoi, tra ve vat lieu se dung (nhuom mau vung); bo trong thi dung mau goc.
func add(path: String, at: Transform3D, ink := Callable()) -> void:
	for p: Array in parts(path):
		add_mesh(p[0], at * (p[1] as Transform3D), ink.call((p[0] as Mesh).surface_get_material(0)) if ink.is_valid() else null)


func add_mesh(mesh: Mesh, at: Transform3D, ink: Material = null) -> void:
	var key := [mesh, ink, floori(at.origin.z / LONG)]
	if not _piles.has(key):
		_piles[key] = []
	_piles[key].append(at)


func flush(to: Node3D) -> void:
	for key: Array in _piles:
		var list: Array = _piles[key]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = key[0]
		many.instance_count = list.size()
		for i in list.size():
			many.set_instance_transform(i, list[i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = many
		n.material_override = key[1]
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		to.add_child(n)
	_piles.clear()


## Gop moi khoi mau tron (StandardMaterial3D, khong hinh, khong trong suot) duoi `node` thanh mot luoi. `key`: mon giong het nhau thi chi gop mot lan.
static func fuse(node: Node3D, key := "") -> void:
	var gone: Array[MeshInstance3D] = []
	for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		if _plain(m):
			gone.append(m)
	if gone.is_empty():
		return
	var made: Array = _fused.get(key, [])
	if made.is_empty():
		made = [_melt(node, gone), gone[0].cast_shadow]
		if key != "":
			_fused[key] = made
	for m in gone:
		if m.get_child_count() == 0:
			m.free()
		else:
			m.mesh = null
	var one := MeshInstance3D.new()
	one.mesh = made[0]
	one.cast_shadow = made[1]
	node.add_child(one)


## Da gop mon nay chua: roi thi gan luon, khoi xep lai tung khoi.
static func again(node: Node3D, key: String) -> bool:
	if not _fused.has(key):
		return false
	var one := MeshInstance3D.new()
	one.mesh = _fused[key][0]
	one.cast_shadow = _fused[key][1]
	node.add_child(one)
	return true


static func mesh_of(key: String) -> Mesh:
	return _fused[key][0] if _fused.has(key) else null


static func _plain(m: MeshInstance3D) -> bool:
	if m.mesh == null or m.mesh.get_surface_count() != 1 or m.material_override or m.material_overlay:
		return false
	var ink := m.get_active_material(0) as StandardMaterial3D
	return ink != null and ink.albedo_texture == null and ink.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and ink.shading_mode == BaseMaterial3D.SHADING_MODE_PER_PIXEL and ink.cull_mode == BaseMaterial3D.CULL_BACK


static func _melt(node: Node3D, list: Array[MeshInstance3D]) -> Mesh:
	var spots := PackedVector3Array()
	var ways := PackedVector3Array()
	var inks := PackedColorArray()
	var feel := PackedVector2Array()
	var order := PackedInt32Array()
	for m in list:
		var a := m.mesh.surface_get_arrays(0)
		var x := _from(m, node)
		var from := spots.size()
		var own: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ink := m.get_active_material(0) as StandardMaterial3D
		spots.append_array(x * own)
		ways.append_array(Transform3D(x.basis.inverse().transposed(), Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		var tone := PackedColorArray()
		tone.resize(own.size())
		tone.fill(ink.albedo_color)
		inks.append_array(tone)
		var touch := PackedVector2Array()
		touch.resize(own.size())
		touch.fill(Vector2(ink.emission_energy_multiplier if ink.emission_enabled else 0.0, ink.roughness))
		feel.append_array(touch)
		if a[Mesh.ARRAY_INDEX] == null:
			for i in own.size():
				order.append(from + i)
		else:
			for i: int in a[Mesh.ARRAY_INDEX]:
				order.append(from + i)
	for i in ways.size():
		ways[i] = ways[i].normalized()
	var all := []
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX] = spots
	all[Mesh.ARRAY_NORMAL] = ways
	all[Mesh.ARRAY_COLOR] = inks
	all[Mesh.ARRAY_TEX_UV] = feel
	all[Mesh.ARRAY_INDEX] = order
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	if _ink == null:
		_ink = ShaderMaterial.new()
		_ink.shader = PAINT
	out.surface_set_material(0, _ink)
	return out


static func _from(n: Node3D, top: Node3D) -> Transform3D:
	var x := Transform3D.IDENTITY
	var at: Node = n
	while at != top and at is Node3D:
		x = (at as Node3D).transform * x
		at = at.get_parent()
	return x
