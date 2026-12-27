extends SceneTree
# Extract the same red gauntlet and gold trim for the camera-space punch.
func _initialize():
	var obj=load("res://art/Guardian.glb").instantiate()
	root.add_child(obj)
	var body=obj.find_children("*","MeshInstance3D")[0]
	var ids=[]
	for i in body.skin.get_bind_count():
		if body.skin.get_bind_name(i) in ["ArmL","ElbowL"]:ids.append(i)
	var out=ArrayMesh.new()
	for i in body.mesh.get_surface_count():
		var a=body.mesh.surface_get_arrays(i)
		var weights=a[Mesh.ARRAY_WEIGHTS]
		var bones=a[Mesh.ARRAY_BONES]
		var verts=a[Mesh.ARRAY_VERTEX]
		var indices=a[Mesh.ARRAY_INDEX]
		var keep={}
		for j in verts.size():
			if verts[j].y>1.39:continue
			for k in range(j*4,j*4+4):
				if bones[k] in ids and weights[k]>.2:
					keep[j]=true
					break
		if keep.is_empty():continue
		var remap={}
		var idx=PackedInt32Array()
		var v=PackedVector3Array()
		var c=PackedColorArray()
		var normals=PackedVector3Array()
		for j in range(0,indices.size(),3):
			if not (indices[j] in keep and indices[j+1] in keep and indices[j+2] in keep):continue
			for k in range(j,j+3):
				var ind=indices[k]
				if not remap.has(ind):
					remap[ind]=v.size()
					v.append(verts[ind]-Vector3(.317,.914,-.042))
					c.append(a[Mesh.ARRAY_COLOR][ind])
					normals.append(a[Mesh.ARRAY_NORMAL][ind])
				idx.append(remap[ind])
		if idx.is_empty():continue
		var data=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=v
		data[Mesh.ARRAY_NORMAL]=normals
		data[Mesh.ARRAY_COLOR]=c
		data[Mesh.ARRAY_INDEX]=idx
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		out.surface_set_material(out.get_surface_count()-1,body.mesh.surface_get_material(i).duplicate())
	print("Glove surfaces ",out.get_surface_count()," ",out.get_aabb())
	var err=ResourceSaver.save(out,"res://art/Glove.res",ResourceSaver.FLAG_COMPRESS)
	obj.queue_free()
	quit(err)
