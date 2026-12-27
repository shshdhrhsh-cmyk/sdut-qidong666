# Blender background converter for the supplied display sculpt. Never saves the original file.
import bpy,numpy as np,struct,json,math,re,sys
from pathlib import Path
from collections import defaultdict
dest=Path(sys.argv[-1])
scene=bpy.context.scene
assets=list(scene.objects)
for o in assets:
 if o.type=='MESH':
  for m in o.modifiers:
   if m.type=='SUBSURF': m.levels=0
  count=len(o.data.vertices)
  ratio=.94
  if count>100000:ratio=.082
  elif '眼球' in o.name:ratio=.16
  elif '耳廓' in o.name:ratio=.12
  elif count>5000:ratio=.28
  elif count>500:ratio=.52
  if '星条披风' in o.name:ratio=.16
  if count<=500:ratio=.46
  if count>60:
   mod=o.modifiers.new('Realtime','DECIMATE');mod.ratio=ratio
 elif o.type=='CURVE':
  o.data.bevel_resolution=0
  o.data.resolution_u=2
dg=bpy.context.evaluated_depsgraph_get()
S=.235
def axis(p):return p[..., [0,2,1]]*np.array([-1.,1.,1.])
def unit(x):return x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),1e-9)
def arr(obj,k,n):
 v=np.empty(len(obj)*n,'f');obj.foreach_get(k,v);return v.reshape(-1,n)
def point(o,p):
 a=np.array(o.matrix_world)
 return p@a[:3,:3].T+a[:3,3]
# Bind axes parallel to engine axes. Local Y points up, -Z forward.
bones=[];parents=[];centers=[]
def joint(n,p,prev=0):
 bones.append(n);parents.append(prev);centers.append(axis(np.asarray(p))*S)
joint('Root',(0,0,0))
joint('Spine',(0,0,4.31))
joint('Head',(0,.008,7.09),1)
for t in [-1,1]:
 j=len(bones);q='L' if t<0 else 'R'
 joint('Arm'+q,(t*1.03,0,6.36),1)
 joint('Elbow'+q,(t*1.30,.045,5.16),j)
 joint('Thigh'+q,(t*.435,.0,4.19))
 joint('Knee'+q,(t*.565,.0,2.25),j+2)
 joint('Foot'+q,(t*.72,.04,.51),j+3)
 joint('Mantle'+q,(t*1.01,0,6.38),1)
for j in range(6):joint('Cape'+str(j),(0,[.45,.74,.89,1.02,1.2,1.36][j],6.62-j*1.07),1 if j==0 else len(bones)-1)
def weights(n,v):
 z=v[:,2]; q='L' if v[:,0].mean()<0 else 'R'
 def smooth(low,high):
  a=np.clip((z-low)/(high-low),0,1)
  return a*a*(3-2*a)
 if n.startswith(('星条','星绣','缝边','下摆','披风')):
  k=np.clip((6.62-z)/1.07-.32,0,5)
  return {f'Cape{j}':np.maximum(0,1-abs(k-j)) for j in range(6)}
 if n.startswith(('面部','发际','眉毛','眼球','睫毛','金发','两鬓','顶部','耳廓','鬓角')):return {'Head':1}
 if n.startswith('颈部'):
  a=smooth(6.9,7.32);return {'Head':a,'Spine':1-a}
 if n.startswith(('腿','侧拼缝','膝盖','靴','红色战靴')):
  a=smooth(1.89,2.62);b=smooth(.27,.82)
  return {'Thigh'+q:a,'Knee'+q:b-a,'Foot'+q:1-b}
 if n.startswith(('金肩','肩甲','肩铠','铆钉','铠缘','鹰','黑曜石')):return {'Mantle'+q:1}
 if n.startswith(('手臂','手套','长手套','拇指','握紧','指节','腕褶','臂')):
  a=smooth(4.89,5.47);return {'Arm'+q:a,'Elbow'+q:1-a}
 if n.startswith('一体战衣'):
  a=smooth(4.04,4.78);return {'Spine':a,'Root':1-a}
 if n.startswith(('腰带','金腰带','喙','尾羽','徽记','羽轴','胸羽')):return {'Root':1}
 return {'Spine':1}
def skin(n,p):
 ws=weights(n,p);out=np.zeros((len(p),len(bones)),'f')
 for k,v in ws.items():out[:,bones.index(k)]=v
 idx=np.argpartition(-out,3,axis=1)[:,:4]
 return idx,np.take_along_axis(out,idx,axis=1)
def tex(im,uv):
 a=images[im.name];x=np.minimum((uv[:,0]*a.shape[1]).astype(int),a.shape[1]-1);y=np.minimum((uv[:,1]*a.shape[0]).astype(int),a.shape[0]-1)
 return a[y.clip(0),x.clip(0),:3]
images={}
for im in bpy.data.images:
 buf=np.empty(im.size[0]*im.size[1]*4,'f');im.pixels.foreach_get(buf);images[im.name]=buf.reshape(im.size[1],im.size[0],4)
groups=defaultdict(list)
def put(cat,n,v,nor,c,tri):
 idx,w=skin(n,v)
 groups[cat].append((axis(v)*S,axis(nor),c,idx,w,tri))
def strand(o):
 data=o.data
 r=arr(data.attributes['radius'].data,'value',1).flatten()
 rgb=arr(data.attributes['Tint'].data,'color',4)[:,:3]
 brow=o.name.startswith(('眉毛','睫毛'))
 stage=o.name.startswith('金发')
 stride=4 if brow else (13 if stage else 28)
 k=5 if brow else (11 if stage else 6)
 ids=np.array([np.linspace(c.first_point_index,c.first_point_index+c.points_length-1,k).astype(int) for i,c in enumerate(data.curves) if i%stride==0])
 pts=point(o,arr(data.points,'position',3)[ids])
 tint=rgb[ids if len(rgb)==len(r) else np.arange(0,len(data.curves),stride)[:,None]]
 tint=np.broadcast_to(tint,pts.shape)
 axis1=unit(np.gradient(pts,axis=1))
 radial=unit(pts-[0,.03,7.68])
 across=unit(np.cross(axis1,radial))
 width=np.clip(r[ids]*(2 if brow else 4.3),.0012,.004 if brow else .013)[...,None]
 v=np.stack((pts-across*width,pts+across*width),axis=2).reshape(-1,3)
 normal=unit(np.stack((radial-across*.4,radial+across*.4),axis=2).reshape(-1,3))
 base=np.arange(0,len(v),2).reshape(-1,k)[:,:-1].reshape(-1,1)
 tri=(base+[0,1,2,2,1,3]).reshape(-1,3)
 # Face the strand outwards for two-sided lighting.
 reverse=(np.cross(v[tri[:,1]]-v[tri[:,0]],v[tri[:,2]]-v[tri[:,0]])*normal[tri[:,0]]).sum(1)<0
 tri[reverse]=tri[reverse,::-1]
 put('Hair',o.name,v,normal,np.repeat(tint.reshape(-1,3),2,axis=0),tri)
for o in assets:
 n=o.name
 if o.hide_render or n.startswith(('展示圆台','饰环')):continue
 if o.type=='CURVES':
  strand(o);continue
 if o.type not in ['CURVE','MESH']:continue
 ob=o.evaluated_get(dg)
 m=ob.to_mesh(preserve_all_data_layers=True,depsgraph=dg)
 if not m.vertices or not m.materials:ob.to_mesh_clear();continue
 v=point(o,arr(m.vertices,'co',3))
 nor=unit(arr(m.vertices,'normal',3)@np.linalg.inv(np.array(o.matrix_world)[:3,:3]))
 m.calc_loop_triangles()
 tri=np.array([t.vertices[:] for t in m.loop_triangles],dtype=int)
 mi=np.array([t.material_index for t in m.loop_triangles])
 for ix,ma in enumerate(m.materials):
  ids=tri[mi==ix]
  if not len(ids):continue
  mat=ma.name
  cat='Metal' if mat.startswith(('古铜','浅金','鎏金')) else 'Fabric'
  if '皮革' in mat:cat='Leather'
  sh=next(k for k in ma.node_tree.nodes if k.type=='BSDF_PRINCIPLED')
  c=np.tile(sh.inputs[0].default_value[:3],(len(v),1))
  if mat.startswith('发根'):c[:]=[.255,.128,.04];cat='Hair'
  if mat.startswith('午夜蓝'):c[:]=[.012,.041,.101]
  if mat.startswith(('颈部','皮肤','角膜')):cat='Skin'
  if mat.startswith(('皮肤','角膜')) and len(m.uv_layers):
   maps=[i.image for i in ma.node_tree.nodes if i.type=='TEX_IMAGE']
   def fetch(k):
    a=np.zeros_like(c)
    a[np.array([l.vertex_index for l in m.loops])]=tex(maps[k],arr(m.uv_layers[k].data,'uv',2))
    return a
   if len(maps)==2 and '融合' in m.attributes:
    a=arr(m.attributes['融合'].data,'value',1).clip(0,1)
    c=(fetch(0)*(1-a)+fetch(1)*a)**.84*[.884,.807,.77]
   elif mat.startswith('角膜'):
    # Approximate the original grey-blue cornea at game resolution.
    cat='Eye'
    x=v[:,0]-np.sign(v[:,0].mean())*.146
    z=v[:,2]-7.636
    r=np.hypot(x,z)
    c[:]=[.68,.585,.50]
    mask=(v[:,1]<-.277)&(r<.048)
    stripe=.55+.25*np.sin(34*np.arctan2(x,z))+.18*np.cos(r*640)
    c[mask]=np.array([.052,.126,.166])*stripe[mask,None]
    c[mask&(r>.041)]=[.01,.022,.031]
    c[mask&(r<.021)]=[.002,.002,.003]
    c[mask&(np.hypot(x+.011,z-.013)<.006)]=[.87,.96,.99]
  take,ind=np.unique(ids,return_inverse=True)
  put(cat,n,v[take],nor[take],c[take],ind.reshape(-1,3))
 ob.to_mesh_clear()
buf=bytearray()
nodes=[{'name':'Guardian','mesh':0,'skin':0}];prims=[]
doc={'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':[0,1]}],'nodes':nodes,'accessors':[],'bufferViews':[],'meshes':[{'primitives':prims}],'materials':[]}
def acc(a,kind='VEC3',dt='<f4',pos=False):
 start=len(buf);buf.extend(np.asarray(a,dtype=dt).tobytes());length=len(buf)-start;buf.extend(bytes(-len(buf)%4))
 item=dict(bufferView=len(doc['bufferViews']),componentType={'<f4':5126,'u1':5121,'<u4':5125}[dt],count=len(a),type=kind)
 if pos:item.update(min=a.min(0).tolist(),max=a.max(0).tolist())
 doc['bufferViews'].append(dict(buffer=0,byteOffset=start,byteLength=length));doc['accessors'].append(item)
 return len(doc['accessors'])-1
ibm=[]
for i,name in enumerate(bones):
 offset=centers[i]-centers[parents[i]] if i else centers[0]
 nodes.append(dict(name=name,translation=offset.tolist()))
 if i:nodes[parents[i]+1].setdefault('children',[]).append(i+1)
 im=np.eye(4);im[3,:3]=-centers[i];ibm.append(im)
doc['skins']=[dict(joints=list(range(1,len(nodes))),inverseBindMatrices=acc(np.array(ibm),'MAT4'),skeleton=1)]
for cat,b in groups.items():
 offset=0;faces=[]
 for batch in b:
  faces.append(batch[-1]+offset);offset+=len(batch[0])
 v,n,c,j,w=[np.concatenate(a) for a in list(zip(*b))[:5]]
 idx=np.concatenate(faces).flatten()
 print(cat,len(v),len(idx)//3, c.mean(0))
 assert np.isfinite(c).all() and np.allclose(w.sum(1),1)
 rough={'Metal':.31,'Eye':.2,'Leather':.36,'Fabric':.55,'Skin':.58,'Hair':.49}[cat]
 mat=dict(name=cat,doubleSided=True,pbrMetallicRoughness=dict(metallicFactor=.73 if cat=='Metal' else .03,roughnessFactor=rough))
 attrs=dict(POSITION=acc(v,pos=True),NORMAL=acc(n),COLOR_0=acc(c.clip(0,1)),JOINTS_0=acc(j,'VEC4','u1'),WEIGHTS_0=acc(w,'VEC4'))
 prims.append(dict(attributes=attrs,material=len(doc['materials']),indices=acc(idx,'SCALAR','<u4')))
 doc['materials'].append(mat)
doc['buffers']=[dict(byteLength=len(buf))]
data=json.dumps(doc,separators=(',',':')).encode();data+=b' '*(-len(data)%4)
dest.write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(buf)+len(data),len(data),b'JSON')+data+struct.pack('<I4s',len(buf),b'BIN\0')+buf)
print('exported',dest)

