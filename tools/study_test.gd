extends SceneTree
## Import the neutral rig outside res:// and sample the exported bone tracks.
func _initialize():
	check.call_deferred()

func check():
	var doc = GLTFDocument.new()
	var state = GLTFState.new()
	var path = ProjectSettings.globalize_path("res://../rigged/study/WalkStudy.glb")
	if doc.append_from_file(path,state) != OK:
		quit(1)
		return
	var model = doc.generate_scene(state)
	root.add_child(model)
	await process_frame
	var rig = model.find_children("*","Skeleton3D",true,false)[0]
	var player = model.find_children("*","AnimationPlayer",true,false)[0]
	var failed = rig.get_bone_count()!=17
	for clip in ["Idle","Wave","Walk","Run","Jump","Fall"]:
		if not player.has_animation(clip):
			push_error("Missing "+clip)
			failed = true
			continue
		player.play(clip)
		player.speed_scale = 0.
		var bone = "Hand.R" if clip in ["Idle","Wave"] else "Foot.R"
		var lo = Vector3.INF
		var hi = -Vector3.INF
		for i in 25:
			player.seek(player.current_animation_length*i/24.,true)
			await process_frame
			var pos = rig.get_bone_global_pose(rig.find_bone(bone)).origin
			lo = lo.min(pos)
			hi = hi.max(pos)
		print(clip," ",bone," ",lo," to ",hi)
		if not lo.is_finite() or not hi.is_finite() or (hi-lo).length()<.002: failed = true
		if clip=="Wave" and hi.y<1.45: failed = true
		if clip in ["Walk","Run","Jump"] and (lo.y<.025 or hi.y-lo.y<.08): failed = true
	quit(1 if failed else 0)
