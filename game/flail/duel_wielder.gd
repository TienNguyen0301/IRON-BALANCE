extends "res://game/flail/wielder.gd"
## Nguoi dau tay doi: them canh bi ha guc (vang len, nga ngua, nay nhe) va canh thang (nhun nhay an mung).
## Khong dat class_name de goi cap nhat chay duoc tren APK dang cai.

const FLIGHT := 0.55                     ## bay bao lau (gio trong tran, luc cham lai thi thay dai gap bon)
const LYING := 0.30                      ## nam xuong thi nang len chung nay cho lung khong lun vao san

signal landed

var _air := -1.0                         ## >= 0: dang bay, dem gio
var _way := Vector2.ZERO
var _from := 0.0                         ## goc mat luc bat dau nga
var _high := 1.0
var _cheer := -1.0


## Trung don cuoi: vang theo `way`, cao `high`. way = 0 thi quy xuong tai cho.
func fling(way: Vector2, high := 1.25) -> void:
	_air = 0.0
	_way = way
	_from = _face
	_high = high


func cheer() -> void:
	_cheer = 0.0


func _show_body(who: Object, hide_now: bool, delta: float, moving: bool) -> void:
	if _air >= 0.0:
		var had := _air
		_air += delta
		down = smoothstep(0.0, FLIGHT * 0.8, _air)
		if had < FLIGHT and _air >= FLIGHT:
			landed.emit()
	super._show_body(who, hide_now, delta, moving)
	if _air < 0.0 and _cheer < 0.0:
		return
	var up := 0.0
	if _air >= 0.0:
		if _way != Vector2.ZERO:         # nga ngua: lung quay ve huong bay
			body.rotation.y = lerp_angle(_from, atan2(-_way.x, -_way.y), smoothstep(0.0, 0.12, _air))
		var k := _air / FLIGHT
		up = 4.0 * k * (1.0 - k) * _high if k < 1.0 else 0.22 * maxf(0.0, sin((_air - FLIGHT) * PI / 0.2)) if _air < FLIGHT + 0.2 else 0.0
		up += LYING * down
	else:
		_cheer += delta
		up = 0.42 * absf(sin(_cheer * 9.0)) if _cheer < TAU / 9.0 * 1.5 else 0.0
	body._model.position.y = up
	for i in mini(2, who.balls.size()):  # than da doi cho: dat lai chuoi va tay cho khop
		_grab(i, who.balls.size() > 1, 0.4)
