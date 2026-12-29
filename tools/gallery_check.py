"""Blender: open the saved source with --disable-autoexec and run this check."""
import bpy
import json
import struct
from pathlib import Path

source = Path(bpy.data.filepath)
gallery = source.parents[2]/"Godot/gallery"
groups = bpy.context.scene.collection.children
assert len(groups)==2
for group, name in zip(groups, ("Tourer","Skylark")):
    assert len(group.objects)>100
    print(group.name,len(group.objects),"editable parts")
    for obj in group.objects:
        assert obj.type=="MESH" and len(obj.data.vertices)>0
        assert obj.data.materials and obj.data.materials[0] is not None
    raw = (gallery/(name+".glb")).read_bytes()
    magic,version,size,length,kind=struct.unpack_from("<4sIII4s",raw)
    assert (magic,version,size,kind)==(b"glTF",2,len(raw),b"JSON")
    doc=json.loads(raw[20:20+length])
    assert len(doc["meshes"])==1 and not doc.get("animations")
    materials={m["name"]:m for m in doc["materials"]}
    assert materials["Glass"]["alphaMode"]=="BLEND"
    assert "Tread" in materials
    prims=doc["meshes"][0]["primitives"]
    tris=sum(doc["accessors"][p["indices"]]["count"]//3 for p in prims)
    pos=[doc["accessors"][p["attributes"]["POSITION"]] for p in prims]
    lower=[min(a["min"][j] for a in pos) for j in range(3)]
    upper=[max(a["max"][j] for a in pos) for j in range(3)]
    print(name, tris, "triangles",len(materials),"materials",lower,upper)
    assert abs(lower[1])<.01 and upper[1]<2.5
    assert all(-3.6<lower[j]<0<upper[j]<3.6 for j in (0,2))
