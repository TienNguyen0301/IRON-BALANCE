extends SceneTree
## Do thoi gian dung trang va khung cham nhat khi chuyen trang, doi tab, mo bang. Khong dung --headless.
## bash tools/godot.sh --path . --resolution 540x1170 -s tests/tools/page_time.gd
var P
func _initialize(): run.call_deferred()
func run():
	P=root.get_node("Progress"); load("res://tests/tools/shot.gd").state(P,"mid")
	P.open_screen="home"; change_scene_to_file("res://game/menu/menu.tscn")
	for i in 260: await process_frame
	var m=current_scene
	var S={"home":func(): m.show_screen("home"),"market":func(): m.show_screen("market"),"offers":func(): m.show_screen("offers"),"treasury":func(): m.show_screen("treasury"),
	"crew":func(): m.vault.page="info"; m.show_screen("crew"),"skills":func(): m.vault.page="skills"; m.show_screen("crew"),"wear":func(): m.vault.page="wear"; m.show_screen("crew"),
	"workshop":func(): m.show_screen("workshop"),"relics":func(): m.show_screen("relics"),"map":func(): m.show_screen("map"),"chapter":func(): m.show_screen("chapter"),"modes":func(): m.show_screen("modes"),
	"arena":func(): m.show_screen("arena"),"board":func(): m.show_screen("board"),"quests":func(): m.pages.feats=false; m.show_screen("quests"),"feats":func(): m.pages.feats=true; m.show_screen("quests"),"road":func(): m.show_screen("road"),
	"settings":func(): m.show_screen("settings"),"level":func(): m._open_level(18),"card":func(): m.profile.card(),"reward":func(): m.pages.reward({"iron":200,"gems":10,"potion":1})}
	for lap in 2:
		for id in ["market","offers","treasury","home","crew","skills","wear","home","workshop","relics","home","map","chapter","home","modes","home","arena","board","home","quests","feats","home","road","home","settings","home","level","home","card","home","reward","home"]:
			var a=Time.get_ticks_usec(); S[id].call(); var b=Time.get_ticks_usec(); var worst=0; var bad=0; var last=b
			for i in 28:
				await process_frame
				var n=Time.get_ticks_usec(); worst=maxi(worst,n-last); bad+=int(n-last>20000); last=n
			print("N%d %-9s dung %5.1f ms  khung cham nhat %5.1f  khung >20ms: %d"%[lap,id,(b-a)/1000.0,worst/1000.0,bad])
	quit()
