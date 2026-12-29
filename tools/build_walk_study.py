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
# In-place cycles. Solve hip/knee flexion in the sagittal plane from a
# planted ankle target, then cancel lower-leg pitch to keep the sole level.
from math import atan2, acos, hypot, cos, sin, tau, radians, pi


def rotate(name, angle, frame):
    bone = r.pose.bones[name]
    axis = bone.bone.matrix_local.to_3x3().inverted() @ Vector((1,0,0))
    bone.rotation_quaternion = Quaternion(axis, angle)
    bone.keyframe_insert('rotation_quaternion',frame=frame)


def leg(side, back, lift, rise, toe, frame):
    a = r.data.bones['Thigh'+side].length
    b_len = r.data.bones['Shin'+side].length
    drop = .79+rise-lift
    length = min(hypot(back,drop), a+b_len-.00001)
    hip = atan2(back,drop)-acos((length**2+a*a-b_len*b_len)/(2*a*length))
    knee = pi-acos((a*a+b_len*b_len-length**2)/(2*a*b_len))
    upper = hip+atan2(.03,.4)
    lower = knee-atan2(.03,.39)-atan2(.03,.4)
    rotate('Thigh'+side,upper,frame)
    rotate('Shin'+side,lower,frame)
    rotate('Foot'+side,toe-upper-lower,frame)


for name, duration in [('Walk',24),('Run',16),('Jump',24),('Fall',12)]:
    act = b.data.actions.new(name)
    act.use_fake_user = True
    r.animation_data.action = act
    for bone in r.pose.bones:
        bone.matrix_basis.identity()
        bone.rotation_quaternion = Quaternion()
        bone.location = Vector((0,0,0))
    for j in range(duration+1):
        t, frame = j/duration, j+1
        running = name == 'Run'
        jump = name in ('Jump','Fall')
        if jump:
            # Vertical travel belongs to the game controller, not this clip.
            air = sin(pi*t)**2 if name == 'Jump' else .68+.08*sin(t*tau)
            rise = -.105*sin(2*pi*t)**2 if name == 'Jump' else 0
            lean = radians(6*air-80*rise)
        else:
            rise = (-.079 if running else -.046)+( .072 if running else .033)*sin(t*tau)**2
            lean = radians((14 if running else 5)+2*cos(t*tau*2))
        root = r.pose.bones['Hips']
        root.location = root.bone.matrix_local.to_3x3().inverted() @ Vector((0,0,rise))
        root.keyframe_insert('location',frame=frame)
        rotate('Spine',lean,frame)
        rotate('Head',-lean*.7,frame)
        for offset, side in [(0,'.R'),(.5,'.L')]:
            if jump:
                back = air*(.27 if offset else -.21)
                lift = air*(.145 if offset else .22)
                toe = .36*air
                arm = radians(-55*air-220*rise)
                elbow = radians(-32*air)
            else:
                u = (t+offset)%1
                stance = .375 if running else .5
                step = .305 if running else .245
                swing = max(0,(u-stance)/(1-stance))
                back = step*(2*u/stance-1) if u < stance else step*cos(pi*swing)
                lift = (.264 if running else .115)*sin(pi*swing)**2
                toe = (.76 if running else .34)*sin(pi*swing)**2
                arm = radians((42 if running else 23)*cos(tau*u)+(12 if running else 0))
                elbow = radians(-69 if running else -14)
            leg(side,back,lift,rise,toe,frame)
            rotate('Arm'+side,arm,frame)
            rotate('Forearm'+side,elbow,frame)
# Keep the friendly greeting as the opening pose in the editable file.
r.animation_data.action = b.data.actions['Wave']
b.context.preferences.filepaths.save_version = 0
s.frame_end=55
s.frame_set(10)
path=os.path.abspath('rigged/study/WalkStudy')
b.ops.wm.save_as_mainfile(filepath=path+'.blend',compress=True)
b.ops.export_scene.gltf(filepath=path+'.glb',export_animation_mode='ACTIONS')
