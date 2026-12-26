class_name BattleDemo
extends Node
## Chi dung khi phat trien: may tu choi va chup man hinh.
## godot --path . res://game/battle/battle.tscn -- --level=1 --bot=good --shots=DIR --at=6,12,20 [--speed=4]

var battle: Node
var _bot: Script
var _kind := "good"
var _dir := ""
var _at: PackedFloat64Array = []
var _busy := false
var _done := false


static func arg(key: String, fallback := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.get_slice("=", 1)
	return fallback


static func wanted() -> bool:
	return arg("bot") != ""


func _ready() -> void:
	_bot = load("res://tests/sim_bot.gd")
	_kind = arg("bot")
	_dir = arg("shots")
	_at = arg("at", "").split_floats(",", false)
	Engine.time_scale = float(arg("speed", "1"))


func before_step() -> void:
	if battle.sim.phase != BattleSim.Phase.CARDS:
		_bot.act(battle.sim, _kind)


func cards() -> void:
	_busy = true
	await get_tree().create_timer(0.5).timeout
	await _shot("the_%d" % battle.sim.wave)
	battle._pick(0)
	_busy = false


func _process(_delta: float) -> void:
	if _busy:
		return
	var now: float = battle.sim.tick * BattleSim.DT
	if not _at.is_empty() and now >= _at[0]:
		_shot("%05.1f" % _at[0])
		_at.remove_at(0)
	elif not battle._step.is_empty():
		_tutorial()
	elif battle._ended and not _done:
		_done = true
		_end()


func _tutorial() -> void:
	_busy = true
	await get_tree().create_timer(0.7).timeout
	await _shot("huong_dan_%s" % battle._step.when)
	if battle._step.wait == "fire":
		battle.sim.fire()
	battle._close_step()
	_busy = false


func _end() -> void:
	await get_tree().create_timer(1.6).timeout
	await _shot("ket_thuc")
	print("xong: ", "thang" if battle.sim.phase == BattleSim.Phase.WON else "thua")
	get_tree().quit()


func _shot(id: String) -> void:
	if _dir == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/m%d_%s.png" % [_dir, Progress.current_level, id])
