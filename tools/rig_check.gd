extends SceneTree
func _initialize():
	var a=load("res://art/Guardian.glb").instantiate()
	root.add_child(a)
	a.print_tree_pretty()
	var s=a.find_children("*","Skeleton3D")[0]
	for i in s.get_bone_count():
		print(s.get_bone_name(i)," ",s.get_bone_rest(i).origin," ",s.get_bone_pose_rotation(i))
	a.queue_free()
	quit()
