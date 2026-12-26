extends SceneTree
# Export the procedural world before flush() splits it into rendering cells.
# No external meshes, audio, HUD or character data are serialized.
class Snapshot extends "res://campus.gd":
	func flush():
		var dest = OS.get_cmdline_user_args()[0]
		var out = FileAccess.open(dest + "/instances.bin", FileAccess.WRITE)
		for id in batches:
			for tr in batches[id]:
				var p = tr.origin
				var size = tr.basis.get_scale().abs()
				if p.x > 1300 or p.z < -1150 or p.y < -.25: continue
				var kind = int(id.right(1))
				if kind > 3: continue
				# Omit sub-metre fixtures, foliage specks, grilles and small props.
				if size.length() < 1.45 and size.y < .95 and id.left(6)!="fff2bf": continue
				if kind == 0 and size.length() < 4.1 and size.x * size.y * size.z < .092:
					if id.left(6) not in [CREAM,"e7bb45","975949","ede7d8","ffffff","dfaa35"] and not (p.z>315 and abs(p.x-710)<40): continue
				if kind == 3 and size.y < 2.0 and size.length() < 3.2 and id.left(6)!="56874f": continue
				if kind == 2 and size.length() < 2.2: continue
				write(out, kind, id.left(6), tr)
		for cell in grove.flora:
			for tr in grove.flora[cell]:
				write(out, 6 + cell.z, grove.palette[cell.z], tr)
		out.close()
		var terrain = FileAccess.open(dest + "/terrain.bin", FileAccess.WRITE)
		for mesh in lakeside.surfaces:
			var data = mesh.surface_get_arrays(0)
			var verts = data[Mesh.ARRAY_VERTEX]
			var idx = data[Mesh.ARRAY_INDEX]
			terrain.store_32(verts.size())
			terrain.store_32(idx.size())
			terrain.store_buffer(verts.to_byte_array())
			terrain.store_buffer(data[Mesh.ARRAY_NORMAL].to_byte_array())
			terrain.store_buffer(idx.to_byte_array())
		terrain.close()
		super.flush()

	func write(out, kind, color, tr):
		out.store_32((kind << 24) | color.hex_to_int())
		for v in [tr.origin, tr.basis.x, tr.basis.y, tr.basis.z]:
			for i in 3: out.store_float(v[i])

func _initialize():
	var stage = Snapshot.new()
	stage.test = "snapshot"
	root.add_child.call_deferred(stage)
