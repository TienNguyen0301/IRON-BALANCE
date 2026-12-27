extends "res://game/flail/flail_view.gd"
## An dung o sanh, tu quay qua bua dang dung: cung hinh, cung xich, cung vet sang nhu trong tran.

const Meta := preload("res://game/flail/meta.gd")

var _acc := 0.0
var _turn := 0.0


func _ready() -> void:
	war = Sim.new(Meta.Campaign.level(1), 1, Meta.Campaign.kit())
	war._queue.clear()
	war.foes.clear()
	war.barrels.clear()
	war.an = Vector2.ZERO
	war.want = Vector2.ZERO
	weapon = Meta.Campaign.weapon()
	tones = Meta.tones()
	sim = BattleSim.new({"id": 1, "gate_at": 16.0, "waves": [], "machines": [{"side": "L", "platform": 6.8}]}, {})
	_build_light()
	_env.background_mode = Environment.BG_CLEAR_COLOR
	_env.fog_enabled = false
	fx = Fx.new()
	add_child(fx)
	fx.setup(camera)
	_build_an()


func place_camera() -> void:
	camera.fov = 36.0
	camera.position = Vector3(0, LANE_Y + 10.6, 7.0)
	camera.look_at_from_position(camera.position, Vector3(0, LANE_Y + 0.4, 0.3))


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_acc += delta
	while _acc >= Sim.DT:
		_acc -= Sim.DT
		_turn += Sim.DT * (9.0 + 2.0 * sin(_turn * 0.11))
		war.drag(Vector2.from_angle(_turn) * 0.05)
		war.want *= 0.97
		war._move_an()
		for b in war.balls:
			war._swing(b)
		war.events.clear()
	_ahead = clampf(_acc / Sim.DT, 0.0, 1.0)
	_show_an(delta, true)
	if _heads.is_empty():
		_add_ball()
	_show_ball(0, delta)


## O sanh thi im lang.
func _say(_id: String, _pitch := 1.0, _db := 0.0, _every := 45) -> void:
	pass
