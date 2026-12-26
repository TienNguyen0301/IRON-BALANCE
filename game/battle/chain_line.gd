class_name ChainLine
extends MultiMeshInstance3D
## Day xich thang giua hai diem, ghep tu mat xich that. Mat xich neo o dau `to` nen nhin nhu dang duoc keo.

const MAX_LINKS := 60

var _pitch: float
var _size: float


func _init(link: Mesh, size := 1.0) -> void:
	_size = size
	_pitch = link.get_aabb().size.y * size * 0.72
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = link
	multimesh.instance_count = MAX_LINKS
	custom_aabb = AABB(Vector3(-20, -5, -20), Vector3(40, 30, 40))


func span(from: Vector3, to: Vector3) -> void:
	var dir := from - to
	var n := clampi(int(dir.length() / _pitch), 0, MAX_LINKS)
	multimesh.visible_instance_count = n
	if n == 0:
		return
	var up := dir.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	var basis_a := Basis(side, up, side.cross(up)).scaled_local(Vector3.ONE * _size)
	var basis_b := Basis(side.cross(up), up, -side).scaled_local(Vector3.ONE * _size)
	for i in n:
		multimesh.set_instance_transform(i, Transform3D(basis_a if i % 2 else basis_b, to + up * _pitch * (i + 0.5)))
