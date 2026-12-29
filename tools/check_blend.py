import bpy
from math import isfinite
from mathutils import Vector
rig=bpy.data.objects['AtriRig']
bones=rig.data.bones
assert len(bones)==46 and len(bpy.data.actions)==15
assert not bpy.data.libraries
assert len(bpy.data.objects)==7
assert [k.name for k in bpy.data.objects['Eyes'].data.shape_keys.key_blocks]==['Basis','Blink','Smile']
vs=0
for obj in bpy.data.objects:
    if obj.type!='MESH':continue
    assert obj.parent==rig and obj.modifiers[0].object==rig
    assert all(1<=len(v.groups)<=4 and abs(1-sum(a.weight for a in v.groups))<.00015 for v in obj.data.vertices)
    vs+=len(obj.data.vertices)
# Check world-space extents of all deformed mesh surfaces on opening and
# at intermediate keys. Fail immediately for singular or exploding joints.
dg=bpy.context.evaluated_depsgraph_get()
n=0
for act in bpy.data.actions:
    rig.animation_data.action=act
    for f in range(1,int(act.frame_range[1])+1,4):
        bpy.context.scene.frame_set(f)
        for obj in bpy.data.objects:
            if obj.type!='MESH':continue
            ob=obj.evaluated_get(dg)
            for point in ob.bound_box:
                p=ob.matrix_world@Vector(point)
                assert all(isfinite(x) for x in p) and p.z>-.16 and p.z<1.96 and abs(p.x)<1.05 and abs(p.y)<1.14,(act.name,f,obj.name,p)
        n+=1
print('ATRI rig verified',len(bones),'bones',vs,'fully weighted vertices',len(bpy.data.actions),'actions',n,'sampled frames')
