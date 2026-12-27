extends RefCounted

# One interlocking pair. The outer edges are chamfered, the exposed seam is
# lighter. The two box proxies deliberately ignore the little zigzags.
const SEAMS = [
	[0.04, -0.12, 0.06, -0.05, 0.1],
	[-0.08, 0.1, -0.06, 0.12, -0.03],
	[0.1, -0.05, 0.12, -0.1, -0.05],
]

static func triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, tint: Color, filling := false):
	tool.set_uv(Vector2(1.0 if filling else 0.0, 0))
	tool.set_color(tint)
	tool.set_normal((c - a).cross(b - a).normalized())
	for p in [a, b, c]:
		tool.add_vertex(p)

static func mesh_for(side: int, variant: int, color: Color, material: Material) -> ArrayMesh:
	var tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profile = PackedVector2Array()
	for i in 5:
		profile.append(Vector2(SEAMS[variant][i], -0.4 + 0.2 * i))
	profile.append_array(PackedVector2Array([
		Vector2(side * 0.85, 0.4), Vector2(side * 0.96, 0.29),
		Vector2(side * 0.96, -0.29), Vector2(side * 0.85, -0.4)
	]))
	var front = PackedVector3Array()
	var back = PackedVector3Array()
	for p in profile:
		front.append(Vector3(p.x - side * 0.48, p.y, 0.42))
		back.append(Vector3(p.x - side * 0.48, p.y, -0.42))
	# Roll the outside rim into the broad faces, keeping the seam aligned.
	var rim = PackedVector3Array()
	var underside = PackedVector3Array()
	for i in profile.size():
		var p = front[i]
		if i >= 5:
			p.x -= side * 0.055
		p.y *= 0.89
		rim.append(p)
		underside.append(Vector3(p.x, p.y, -p.z))
		front[i].z -= 0.055
		back[i].z += 0.055
	var tint = color.srgb_to_linear()
	var indices = Geometry2D.triangulate_polygon(profile)
	for i in range(0, indices.size(), 3):
		var a = indices[i]
		var b = indices[i + 1]
		var c = indices[i + 2]
		triangle(tool, rim[a], rim[c], rim[b], tint)
		triangle(tool, underside[a], underside[b], underside[c], tint)
	for i in profile.size():
		var j = (i + 1) % profile.size()
		var face = tint.lerp(Color("fff4d5").srgb_to_linear(), 0.55) if i < 4 else tint
		var a = i if side == 1 else j
		var b = j if side == 1 else i
		triangle(tool, front[a], back[a], back[b], face, i < 4)
		triangle(tool, front[a], back[b], front[b], face, i < 4)
		triangle(tool, rim[a], front[a], front[b], face, i < 4)
		triangle(tool, rim[a], front[b], rim[b], face, i < 4)
		triangle(tool, back[a], underside[a], underside[b], face, i < 4)
		triangle(tool, back[a], underside[b], back[b], face, i < 4)
	tool.set_material(material)
	return tool.commit()
