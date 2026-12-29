import bpy as b, math, os
from mathutils import Vector, Quaternion
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.fps=24
b.ops.object.armature_add(enter_editmode=True)
r=b.context.object
r.name='WalkStudy'
bones=r.data.edit_bones
bones.remove(bones[0])
pieces=[]
def segment(name,a,z,w,p=None):
    t=bones.new(name)
    t.head=a;t.tail=z
    if p:t.parent=bones[p]
    pieces.append((name,Vector(a),Vector(z),w))
segment('Hips',(0,0,.82),(0,0,.98),.15)
segment('Spine',(0,0,.98),(0,0,1.18),.125,'Hips')
segment('Chest',(0,0,1.18),(0,0,1.4),.18,'Spine')
segment('Neck',(0,0,1.4),(0,0,1.49),.055,'Chest')
segment('Head',(0,0,1.49),(0,0,1.74),.116,'Neck')
for i,k in [(-1,'.R'),(1,'.L')]:
    x=i*.093
    segment('Thigh'+k,(x,0,.88),(x,-.03,.48),.083,'Hips')
    segment('Shin'+k,(x,-.03,.48),(x,0,.09),.063,'Thigh'+k)
    segment('Foot'+k,(x,.035,.068),(x,-.18,.068),.068,'Shin'+k)
    segment('Arm'+k,(i*.174,0,1.34),(i*.25,0,1.06),.059,'Chest')
    segment('Forearm'+k,(i*.25,0,1.06),(i*.28,-.04,.82),.049,'Arm'+k)
    segment('Hand'+k,(i*.28,-.04,.82),(i*.29,-.06,.675),.045,'Forearm'+k)
b.ops.object.mode_set(mode='OBJECT')
r.show_in_front=True
r.data.display_type='STICK'
for n,a,z,w in pieces:
    b.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,location=(a+z)/2)
    m=b.context.object
    m.scale=(w,w*.82 if n in ('Chest','Spine','Hips') else w,(a-z).length*.56)
    m.rotation_euler=(z-a).to_track_quat('Z','Y').to_euler()
    b.ops.object.transform_apply(location=True,rotation=True,scale=True)
    m.vertex_groups.new(name=n).add(range(len(m.data.vertices)),1,'REPLACE')
    m.parent=r
    m.modifiers.new('Skin','ARMATURE').object=r
b.ops.object.select_all(action='DESELECT')
for m in r.children:m.select_set(True)
b.context.view_layer.objects.active=r.children[0]
b.ops.object.join()
b.context.object.name='JointStudy'
b.ops.object.shade_smooth()
b.ops.object.select_all(action='DESELECT')
r.select_set(True)
b.context.view_layer.objects.active=r
r.animation_data_create()
for name,values in [('Idle',[0,0,0,0,0]),('Wave',[0,1,.8,1,.8,1,0])]:
    act=b.data.actions.new(name)
    act.use_fake_user=True
    r.animation_data.action=act
    for j,v in enumerate(values):
        for n,d in [('Chest',1.5*math.sin(j*math.pi/2)),('Arm.R',90*min(1,v*2)),('Forearm.R',98*v),('Hand.R',(-12 if v==.8 else 8*v))]:
            p=r.pose.bones[n]
            axis=p.bone.matrix_local.to_3x3().inverted() @ Vector((1,0,0) if n=='Chest' else (0,1,0))
            p.rotation_quaternion=Quaternion(axis,math.radians(d))
            p.keyframe_insert('rotation_quaternion',frame=1+j*9)
s.frame_end=55
s.frame_set(10)
path=os.path.abspath('rigged/study/WalkStudy')
b.ops.wm.save_as_mainfile(filepath=path+'.blend',compress=True)
b.ops.export_scene.gltf(filepath=path+'.glb',export_animation_mode='ACTIONS')
