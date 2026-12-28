extends SceneTree
## Vao tran / ve sanh / dau hang nhieu vong, soi node, bo nho, node mo coi, tween con chay, time_scale.
## bash tools/godot.sh [--headless] --fixed-fps 60 --path . -s tests/tools/leak.gd -- SO_VONG
func _initialize(): run.call_deferred()
func wait(n):
	for i in n: await process_frame
func go(path):
	(load("res://game/core/veil.gd") as GDScript).go(path)
	for i in 400:
		await process_frame
		if current_scene and current_scene.scene_file_path==path and i>30 and root.get_children().all(func(n): return not (n is CanvasLayer and n.visible)): break
	await wait(20)
func row(name_):
	var m=func(k): return Performance.get_monitor(k)
	return "%-9s node %5d  doi tuong %6d  mo coi %3d  tai nguyen %4d  tinh %6.1f MB  vram %6.1f MB  tween %2d  time_scale %.2f"%[name_,m.call(Performance.OBJECT_NODE_COUNT),m.call(Performance.OBJECT_COUNT),m.call(Performance.OBJECT_ORPHAN_NODE_COUNT),m.call(Performance.OBJECT_RESOURCE_COUNT),m.call(Performance.MEMORY_STATIC)/1e6,m.call(Performance.RENDER_VIDEO_MEM_USED)/1e6,get_processed_tweens().size(),Engine.time_scale]
func run():
	var P=root.get_node("Progress"); P.keep=false; P.sound=true; P.music=true; seed(5)
	for i in range(1,31): P.war.stars[str(i)]=2
	P.war.duel={"cups":900,"top":900}
	for i in 31: P.war.seen.append("before_%d"%i); P.war.seen.append("after_%d"%i)
	var F=load("res://game/flail/flail.gd"); var Bot=load("res://tests/flail_bot.gd"); var D=load("res://game/flail/duel.gd"); D.auto="0.6"
	var many=int(OS.get_cmdline_user_args()[0]); var t0=Time.get_ticks_msec()
	for n in many:
		P.open_screen="home"; await go("res://game/menu/menu.tscn"); 
		if n%2==0 or n==many-1: print("%2d "%n,row("sanh")," %ds"%((Time.get_ticks_msec()-t0)/1000))
		F.current=[1,7,12,17,22,27,30,5][n%8]; F.mode=""; await go("res://game/flail/flail.tscn")
		var g=current_scene
		for k in 260:
			if not is_instance_valid(g) or g._ended: break
			if g.sim.phase==1 and g.hud._modal: g._pick(0)
			Bot.act(g.sim,"good"); await process_frame
		if n%3==0:
			g.sim.life=1; g.sim._hurt(g.sim.foes[0].at if g.sim.foes else Vector2.ZERO,99) if g.sim.has_method("_hurt") else 0
			await wait(150)
		elif n%3==1: g.view.finale(g.sim.an,1.0)
		if n%4==0: print("%2d "%n,row("tran %d"%F.current))
		if n%2==0:
			await go("res://game/flail/duel.tscn"); await wait(500)
			if n%4==0: current_scene.duel.b.hp=0.5 if current_scene.duel.b.get("hp")!=null else 0; await wait(30)      # roi dung luc dang cham
			print("%2d "%n,row("dau"))
	P.open_screen="home"; await go("res://game/menu/menu.tscn"); await wait(120)
	print("cuoi ",row("sanh")); Node.print_orphan_nodes(); quit()
