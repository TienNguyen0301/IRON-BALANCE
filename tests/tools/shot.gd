extends SceneTree
## Chup cac man hinh ngoai tran voi nguoi choi moi, giua chung, hay da co het.
## bash tools/godot.sh --path . --resolution 540x1170 -s tests/tools/shot.gd -- THU_MUC new|mid|full TAI_THO home,market,crew,...
var P
func _initialize(): run.call_deferred()
static func state(P, kind):
	P.keep=false; P.sound=false; P.music=false
	P.war={"stars":{},"up":{},"weapon":"hammer","best":0,"seen":[]}; P.iron=0
	if kind=="mid":
		for i in range(1,18): P.war.stars[str(i)]=3 if i<11 else 2
		P.iron=640; P.war.gems=95; P.war.xp=520; P.war.best=9; P.war.up={"power":2}; P.war.weapon="gear"
		P.war.duel={"cups":840,"top":860,"won":21,"lost":12,"run":3,"paid":2}; P.war.stats={"kills":950,"blast":60,"combo":31,"boss":3}; P.war.worn=["boots","flint"]; P.war.bag={"potion":2}; P.war.skins=["fire"]; P.war.skin="fire"
		P.war.me={"name":"Tuấn"}
	if kind=="full":
		P.war.hard={}
		for i in range(1,31): P.war.stars[str(i)]=3; P.war.hard[str(i)]=3
		P.iron=1234567; P.war.gems=7654321; P.war.xp=99520; P.war.best=57; P.war.weapon="dragon"
		var C=load("res://game/flail/campaign.gd")
		for u in C.UPGRADES: P.war.up[u]=C.UPGRADES[u].prices.size()
		P.war.arms=C.WEAPONS.keys(); P.war.heroes=["an","linh"]+load("res://game/flail/crew.gd").HEROES.keys(); P.war.hero="linh"
		P.war.outfits=load("res://game/flail/crew.gd").OUTFITS.keys()
		P.war.duel={"cups":12840,"top":12860,"won":2100,"lost":1200,"run":33,"paid":2}; P.war.stats={"kills":1950000,"blast":6000,"combo":931,"boss":1003}; P.war.worn=["boots","flint","badge"]; P.war.bag={"potion":222,"keg":111,"cards":99}
		P.war.skins=load("res://game/flail/meta.gd").SKINS.keys(); P.war.skin="fire"; P.war.me={"name":"WWWWWMMMMMWWWW","frame":"legend"}
func run():
	P=root.get_node("Progress")
	var a=OS.get_cmdline_user_args()
	state(P,a[1]); load("res://game/core/ui_kit.gd").notch=float(a[2])
	P.open_screen="home"
	change_scene_to_file("res://game/menu/menu.tscn")
	for i in 40: await process_frame
	var m=current_scene
	var lv={"new":1,"mid":18,"full":30}[a[1]]
	for id in a[3].split(","):
		m._close_pop()
		match id:
			"level": m.show_screen("home"); m._open_level(lv)
			"endless": m.show_screen("modes"); m._open_endless()
			"skills": m.vault.page="skills"; m.show_screen("crew")
			"wear": m.vault.page="wear"; m.show_screen("crew")
			"crew": m.vault.page="info"; m.show_screen("crew")
			"feats": m.pages.feats=true; m.show_screen("quests"); m.pages.feats=false
			"card": m.show_screen("home"); m.profile.card()
			"name": m.show_screen("home"); m.profile.rename()
			"pics": m.show_screen("home"); m.profile._tab="pics"; m.profile.look()
			"frames": m.show_screen("home"); m.profile._tab="frames"; m.profile.look()
			"relic": m.show_screen("relics"); m.pages._relic("boots")
			"arm": m.show_screen("workshop"); m._sell_arm("dragon")
			"reward": m.show_screen("home"); m.pages.reward({"iron":200,"gems":10,"potion":1})
			"short": m.show_screen("workshop"); m.vault.short(10000000)
			"hard": m._region=2; m._hard=true; m.show_screen("chapter")
			"chest", "chest_gold": m.show_screen("market"); m.pages._chest(id)
			"deal": m.show_screen("home"); m.vault.confirm("starter")
			"first": m.show_screen("home"); m.vault.first()
			"gift2": P.war.day={}; load("res://game/flail/meta.gd").deal_buy(0); m.show_screen("market")
			"core": m.show_screen("workshop"); m._sell_core()
			_: m.show_screen(id)
		for i in 40: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s_%s.png"%[a[0],a[1],id])
	quit()
