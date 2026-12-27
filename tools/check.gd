extends SceneTree
func _init(): run.call_deferred()
func run():
	for d in ["core","combat","actors","levels","ui","tests","."]:
		var da=DirAccess.open("res://"+d)
		if da: for f in da.get_files(): if f.ends_with(".gd"): var s=load("res://%s/%s"%[d,f]); if s==null or not s.can_instantiate(): print("BAD ",d,"/",f)
	print("checked"); quit()
