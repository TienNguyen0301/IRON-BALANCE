extends "res://game/flail/flail_view.gd"
## Nguoi dang dung dung o sanh, bua nam nghi ben chan: cung hinh, cung xich nhu trong tran.

const REST := Vector2(1.0, 0.25)         ## cho dau bua nam

const Meta := preload("res://game/flail/meta.gd")

var try_hero := ""                       ## trang Nhan vat: xem thu nguoi chua co
var try_outfit := "-"
var near := false                        ## trang Nhan vat: may quay lai gan
var _turn := 0.0


func _ready() -> void:
	war = Sim.new({"life": 400, "waves": [{"groups": []}], "foes": {}, "cards": {}}, 1, Meta.Campaign.kit())
	war._queue.clear()
	war.foes.clear()
	war.barrels.clear()
	war.an = Vector2.ZERO
	war.want = Vector2.ZERO
	weapon = Meta.Campaign.weapon()
	tones = Meta.tones()
	hero = try_hero if try_hero != "" else Crew.hero()
	outfit = try_outfit if try_outfit != "-" else Crew.outfit()
	sim = BattleSim.new({"id": 1, "gate_at": 16.0, "waves": [], "machines": [{"side": "L", "platform": 6.8}]}, {})
	_build_light()
	_env.background_mode = Environment.BG_CLEAR_COLOR
	_env.fog_enabled = false
	fx = Fx.new()
	add_child(fx)
	fx.setup(camera)
	_build_an()


func place_camera() -> void:
	camera.fov = 30.0
	camera.look_at_from_position(Vector3(0.30, LANE_Y + 2.1, 6.6), Vector3(0.30, LANE_Y + 1.02, 0.0))
	if near:
		camera.fov = 26.0
		camera.look_at_from_position(Vector3(0, LANE_Y + 2.6, 6.4), Vector3(0, LANE_Y + 1.12, 0.0))


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if near:                             # dung nhin thang, quay qua lai cho thay ao
		_turn += delta
		an.position = spot(Vector2.ZERO)
		an.gait = 0.0
		an.animate(0.0, camera.global_basis, false, delta)
		an._bar.visible = false
		an.rotation.y = sin(_turn * 0.8) * 0.7
		an._bend("Spine", 0.03 + 0.025 * sin(_turn * 2.2))
		an._bend("LeftUpperArm", 0.05 * sin(_turn * 2.2))
		an._bend("RightUpperArm", -0.05 * sin(_turn * 2.2))
		return
	# o sanh: dung nhin thang, hai tay cam xich, dau bua nam nghi ben chan
	_turn += delta
	war.events.clear()
	var b := war.balls[0]
	b.at = REST
	b.was = REST
	b.vel = Vector2.ZERO
	_ahead = 1.0
	_show_an(delta, false)
	for h in me.heads:                   # nho lai mot chut cho khoi lan nguoi
		h.scale = Vector3.ONE * 0.68
	an.rotation.y = 0.16 + sin(_turn * 0.6) * 0.10
	an._bend("Spine", 0.03 + 0.025 * sin(_turn * 2.0))


## O sanh thi im lang.
func _say(_id: String, _pitch := 1.0, _db := 0.0, _every := 45) -> void:
	pass
