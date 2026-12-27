extends Node3D
## Hinh cua mot bay o che do Thu Thanh: dung tren be, tu danh, to dan va them sao khi ghep.

const FILES := {"ballista": "ballista", "hammer": "counterweight_hammer", "spikes": "spike_trap", "stone": "stone_launcher", "bridge": "drawbridge", "cage": "holding_cage"}
## Huong mat truoc cua model quay vao duong (be trai; be phai lay doi xung)
const YAW := {"ballista": 180.0, "hammer": 90.0, "spikes": 90.0, "stone": 180.0, "bridge": -90.0, "cage": 90.0}
const ROAD := BattleView.LANE_Y

var kind: String
var level := 1
var side := 0
var model: Node3D
var _part: Node3D                        ## phan dong: dau no, dau bua, chong, can da, van cau, long
var _home: Transform3D
var _road_spikes: Node3D                 ## ban sao chong troi len giua duong
var _chain: ChainLine
var _stars: Array[Sprite3D] = []
var _busy: Tween
var _aim := 0.0


func setup(id: String, lv: int, on_side: int, link: Mesh) -> void:
	kind = id
	model = (load("res://assets/models/traps/%s.glb" % FILES[id]) as PackedScene).instantiate()
	add_child(model)
	_part = model.find_child({"ballista": "Head", "hammer": "Hammer", "spikes": "Spikes", "stone": "Arm", "bridge": "Bridge", "cage": "Cage"}[id], true, false)
	_home = _part.transform
	if id == "stone":                    # da nam tren can, bay di roi hien lai
		(model.find_child("Boulder", true, false) as Node3D).reparent(_part)
	if id in ["hammer", "cage"]:
		_chain = ChainLine.new(link, 0.8)
		_chain.top_level = true
		_chain.visible = false
		add_child(_chain)
	if id == "spikes":
		_road_spikes = _part.duplicate()
		_road_spikes.top_level = true
		_road_spikes.scale = Vector3(1.0, 1.0, 1.35)
		add_child(_road_spikes)
	for i in 4:
		var s := Sprite3D.new()
		s.texture = UiKit.sheet("mark_star")
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.no_depth_test = true
		s.render_priority = 5
		s.pixel_size = 0.5 / s.texture.get_width()
		s.top_level = true
		add_child(s)
		_stars.append(s)
	turn(on_side)
	set_level(lv)


func turn(on_side: int) -> void:
	side = on_side
	model.rotation_degrees.y = YAW[kind] * (1.0 if side == 0 or absf(YAW[kind]) > 100.0 else -1.0)


func set_level(lv: int) -> void:
	level = lv
	model.scale = Vector3.ONE * (0.70 + 0.07 * lv)


## Nay len khi vua dat hoac vua ghep.
func pop(big := false) -> void:
	scale = Vector3.ONE * (0.55 if not big else 1.45)
	var t := create_tween()
	t.tween_property(self, "scale", Vector3.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(_delta: float) -> void:
	for i in 4:
		_stars[i].visible = level > 1 and i < level and visible
		_stars[i].global_position = global_position + Vector3((i - (level - 1) * 0.5) * 0.42, 0.25, 1.05)
	if _chain and _chain.visible:
		_chain.span(global_position + Vector3(0, 2.5 * model.scale.x, 0), _part.global_position + Vector3(0, 0.5, 0))
	if _road_spikes and not (_busy and _busy.is_running()):
		_road_spikes.global_position = _road_at(-1.0)


func _road_at(y: float) -> Vector3:
	return Vector3(BattleView.LANE_X * (side * 2 - 1), ROAD + y, global_position.z)


func _again() -> Tween:
	if _busy:
		_busy.kill()
	_busy = create_tween()
	return _busy


func aim(at: Vector3) -> void:
	_aim = atan2(-(at.x - global_position.x), global_position.z - at.z)
	_part.rotation.y = _aim


## Diem ban ra cua no va may ban da.
func muzzle() -> Vector3:
	return _part.global_position + Vector3(0, 0.3 if kind == "ballista" else 1.0, 0)


## Tra ve so giay tu luc goi toi luc cham dich, de hieu ung khop voi don.
func strike(at := Vector3.ZERO, hold := 0.0) -> float:
	var t := _again()
	match kind:
		"ballista":
			aim(at)
			var back := _home.origin + Vector3(sin(_aim), 0, cos(_aim)) * -0.35
			_part.position = back
			t.tween_property(_part, "position", _home.origin, 0.3)
			return 0.0
		"hammer":
			var ground := Vector3(0, ROAD + 0.55, global_position.z)
			_chain.visible = true
			t.tween_property(_part, "global_position", ground + Vector3(0, 2.4, 0), 0.09)
			t.parallel().tween_property(_part, "scale", Vector3.ONE * 2.0, 0.09)
			t.tween_property(_part, "global_position", ground, 0.07).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			t.tween_interval(0.28)
			t.tween_property(_part, "position", _home.origin, 0.35).set_trans(Tween.TRANS_SINE)
			t.parallel().tween_property(_part, "scale", Vector3.ONE, 0.35)
			t.tween_callback(func() -> void: _chain.visible = false)
			return 0.16
		"spikes":
			_road_spikes.global_position = _road_at(-1.0)
			t.tween_property(_road_spikes, "global_position", _road_at(-0.05), 0.06)
			t.tween_interval(0.16)
			t.tween_property(_road_spikes, "global_position", _road_at(-1.0), 0.2)
			return 0.05
		"stone":
			var stone := _part.find_child("Boulder", true, false) as Node3D
			stone.visible = false
			_part.rotation.x = 0.0
			t.tween_property(_part, "rotation:x", 1.25, 0.13).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			t.tween_interval(0.35)
			t.tween_property(_part, "rotation:x", 0.0, 0.8)
			t.tween_callback(func() -> void: stone.visible = true)
			return 0.0
		"bridge":
			t.tween_property(_part, "rotation:x", deg_to_rad(-51.0), 0.10).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			t.tween_interval(0.2)
			t.tween_property(_part, "rotation:x", 0.0, 0.5)
			return 0.08
		"cage":
			_chain.visible = true
			var big := Vector3.ONE * 1.75
			t.tween_property(_part, "global_position", at + Vector3(0, 0.95, 0), 0.14).set_ease(Tween.EASE_IN)
			t.parallel().tween_property(_part, "scale", big, 0.14)
			t.tween_interval(maxf(0.1, hold - 0.2))
			t.tween_property(_part, "position", _home.origin, 0.4)
			t.parallel().tween_property(_part, "scale", Vector3.ONE, 0.4)
			t.tween_callback(func() -> void: _chain.visible = false)
			return 0.14
	return 0.0


## Dich trong long da guc: thu long ve ngay.
func release() -> void:
	if kind != "cage" or not _chain.visible:
		return
	var t := _again()
	t.tween_property(_part, "position", _home.origin, 0.35)
	t.parallel().tween_property(_part, "scale", Vector3.ONE, 0.35)
	t.tween_callback(func() -> void: _chain.visible = false)
