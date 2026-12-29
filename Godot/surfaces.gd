extends RefCounted
# Binding per shared MultiMesh material. No texture arrays or per-building copies.
const MAPS={0:"concrete_pavement_02",1:"asphalt_02",2:"grass_ground",3:"red_bricks_04",7:"grey_plaster",8:"asphalt_02",9:"granite_tile",10:"grey_plaster",11:"concrete_pavement_02",12:"granite_tile"}
var cache={}
func apply(mat,mode):
	if not MAPS.has(mode):return
	var key=MAPS[mode]
	if not cache.has(key):
		cache[key]=[]
		for channel in ["diff","nor_gl","rough"]:
			cache[key].append(load("res://art/surfaces/%s_%s_1k.jpg"%[key,channel]))
	for i in 3:mat.set_shader_parameter(["scan","relief","micro"][i],cache[key][i])
