extends SceneTree
# Derives upright Walk, Jog and Dash clips from the CC0 library. Writes assets/anim/Gaits.res
const SRC := preload("res://assets/anim/MeleeLib.res")
func _init(): run.call_deferred()
func trk(a: Animation, b: String) -> int: return a.find_track(NodePath("%GeneralSkeleton:"+b), Animation.TYPE_ROTATION_3D)
func amp(a: Animation, b: String, k: float):
	var t := trk(a,b); var m := a.track_get_key_value(t,0) as Quaternion
	for i in range(1,a.track_get_key_count(t)): m = m.slerp(a.track_get_key_value(t,i), 1.0/(i+1))
	for i in a.track_get_key_count(t):
		var q: Quaternion = a.track_get_key_value(t,i); var d := (m.inverse()*q).normalized()
		if d.w<0: d=-d
		a.track_set_key_value(t,i,(m*Quaternion.IDENTITY.slerpni(d,k)).normalized() if k<=1 else (m*Quaternion(d.get_axis().normalized(), d.get_angle()*k) if d.get_angle()>.0005 else m))
func upright(a: Animation, hips: float, chest: float, neck: float):
	var th := trk(a,"Hips"); var rot := Quaternion(Vector3.RIGHT, -deg_to_rad(hips))
	for side in ["LeftUpperLeg","RightUpperLeg"]:
		var t := trk(a,side)
		for i in a.track_get_key_count(t):
			var h := a.rotation_track_interpolate(th, a.track_get_key_time(t,i)); var l: Quaternion = a.track_get_key_value(t,i)
			a.track_set_key_value(t,i,((rot*h).inverse()*h*l).normalized())
	for i in a.track_get_key_count(th): a.track_set_key_value(th,i,(rot*(a.track_get_key_value(th,i) as Quaternion)).normalized())
	for p in [["Chest",-chest],["Neck",neck]]:
		var t := trk(a,p[0])
		for i in a.track_get_key_count(t): a.track_set_key_value(t,i,((a.track_get_key_value(t,i) as Quaternion)*Quaternion(Vector3.RIGHT,deg_to_rad(p[1]))).normalized())
func measure(n: String, lib: AnimationLibrary) -> Array:
	var g := Rig.new(); root.add_child(g); g.build(false,{}); var ap: AnimationPlayer = g.skel.owner.get_node_or_null("AP") if g.skel.owner else null
	if ap==null: ap = g.find_children("AP","AnimationPlayer",true,false)[0]
	g.tree.active=false; ap.add_animation_library("t",lib); ap.play("t/"+n); var L := lib.get_animation(n).length; var prev=null; var d := 0.0; var lean := 0.0; var c := 0; var low := 9.0
	for k in 61:
		ap.seek(L*k/60.0,true); g.skel.force_update_all_bone_transforms(); var f := [g.skel.get_bone_global_pose(g.skel.find_bone("LeftFoot")).origin, g.skel.get_bone_global_pose(g.skel.find_bone("RightFoot")).origin]; var ch := g.skel.get_bone_global_pose(g.skel.find_bone("Neck")).origin-g.skel.get_bone_global_pose(g.skel.find_bone("Hips")).origin; lean+=rad_to_deg(atan2(ch.z,ch.y))/61; low=minf(low,minf(f[0].y,f[1].y))
		if prev!=null:
			var s := 0 if f[0].y+prev[0].y<f[1].y+prev[1].y else 1
			var v: float = prev[s].z-f[s].z
			if v>0: d+=v; c+=1
		prev=f
	return [d/(L*c/60.0), lean, low]
func run():
	var lib := AnimationLibrary.new()
	var w := SRC.get_animation("LightWalking").duplicate(true) as Animation
	for b in ["LeftUpperLeg","RightUpperLeg"]: amp(w,b,1.32)
	for b in ["LeftUpperArm","RightUpperArm"]: amp(w,b,1.35)
	upright(w,5,5,4); lib.add_animation("Walk",w)
	var j := SRC.get_animation("LightRunning").duplicate(true) as Animation
	for b in ["LeftUpperLeg","RightUpperLeg"]: amp(j,b,.96)
	upright(j,9,11,8); lib.add_animation("Jog",j)
	var s := SRC.get_animation("Sprint").duplicate(true) as Animation
	upright(s,10,10,9); lib.add_animation("Dash",s)
	var st := SRC.get_animation("LightIdle").duplicate(true) as Animation; upright(st,4,5,4); lib.add_animation("Stand",st)
	for n in ["Walk","Jog","Dash","Stand"]:
		var a := lib.get_animation(n); var t := a.find_track(NodePath("%GeneralSkeleton:Hips"), Animation.TYPE_POSITION_3D); var dy: float = .102 - measure(n,lib)[2]
		for i in a.track_get_key_count(t): a.track_set_key_value(t,i,(a.track_get_key_value(t,i) as Vector3)+Vector3(0,dy,0))
	for n in ["Walk","Jog","Dash","Stand"]: print(n," natural m/s %.2f  lean %.1f  lowest foot %.3f"%measure(n,lib))
	var o := AnimationLibrary.new(); 
	for n in ["LightWalking","LightRunning","Sprint","LightIdle"]: o.add_animation(n,SRC.get_animation(n))
	for n in ["LightWalking","LightRunning","Sprint","LightIdle"]: print("was ",n," %.2f  lean %.1f  lowest %.3f"%measure(n,o))
	ResourceSaver.save(lib,"res://assets/anim/Gaits.res"); quit()
