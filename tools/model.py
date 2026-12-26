"""Rebuild the standalone campus from the same seeded batches as the game."""
from collections import defaultdict
from io import BytesIO
from pathlib import Path
import json
import struct

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from geometry import box, cylinder, crown, rgb, signs, trees, unit, pavilion

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT/'build'
ORIGIN = np.array([-765., -1150.])
EXTENT = np.array([2070.,1540.])
ATLAS = (4096,3072)


def batches():
    data = np.fromfile(BUILD/'instances.bin', '<u4').reshape(-1,13)
    tags = data[:,0]
    kind = tags >> 24
    color = tags & 0xffffff
    pos = data[:,1:4].view('<f4')
    basis = data[:,4:].view('<f4').reshape(-1,3,3)
    sp, sb, sc = zip(*signs())
    return (np.r_[kind, np.zeros(len(sp),dtype=int)], np.r_[color,sc],
            np.vstack([pos,sp]), np.concatenate([basis,sb]))


def lightmap(kind, pos, basis):
    # Low-frequency occlusion and sun shadows for the ground and pavement only.
    # A single shared embedded image also works in viewers without real-time shadows.
    mask = Image.new('L', ATLAS)
    draw = ImageDraw.Draw(mask)
    scale = ATLAS/EXTENT
    sizes = np.linalg.norm(basis,axis=-1)
    corners = np.array([[-.5,0,-.5],[.5,0,-.5],[.5,0,.5],[-.5,0,.5]])
    projected = (corners @ basis)[:,:,[0,2]] + pos[:,None,[0,2]]
    sun = np.array([.53,-.44])
    for i in np.flatnonzero((kind==0)&(sizes[:,1]>1.1)&(pos[:,1]>.6)):
        low = max(0,pos[i,1]-sizes[i,1]*.5)
        high = pos[i,1]+sizes[i,1]*.5
        points = (projected[i]-ORIGIN+sun*low)*scale
        top = points + sun*(high-low)*scale
        draw.polygon(top.ravel().tolist(),116)
        for j in range(4):
            draw.polygon(np.vstack([points[j-1],points[j],top[j],top[j-1]]).ravel().tolist(),116)
    for i in np.flatnonzero((kind>=6)|(kind==2)):
        x,z = pos[i,[0,2]]
        h = sizes[i,1] if kind[i]>=6 else 0.
        r = sizes[i,[0,2]]*(.36 if h else .46)
        center = pos[i,[0,2]] + sun*(pos[i,1]+h*.66) - ORIGIN
        draw.ellipse(np.r_[(center-r)*scale,(center+r)*scale].tolist(),98)
        if h:
            draw.line([tuple(([x,z]-ORIGIN)*scale), tuple(center*scale)],fill=92,width=1)
    shade = np.array(mask.filter(ImageFilter.GaussianBlur(.94)),dtype='f')
    ambient = np.array(mask.filter(ImageFilter.GaussianBlur(11)),dtype='f')
    rng = np.random.default_rng(513)
    brightness = 242-.48*shade-.22*ambient
    for size, weight in [(48,12),(270,5),(1024,2.8)]:
        noise = rng.normal(128,25,(size*3//4,size)).astype('uint8')
        brightness += (np.array(Image.fromarray(noise).resize(ATLAS),dtype='f')-128)*weight/25
    pixels = np.stack([brightness-.13*shade,brightness-.05*shade,brightness],axis=-1)
    out = BytesIO()
    Image.fromarray(pixels.clip(0,255).astype('uint8')).save(out,format='JPEG',quality=87,optimize=True)
    return out.getvalue()


# Separate non-overlapping atlas tiles keep the shore pattern continuous where
# multiple overlapping ellipses form one lake. Each row gives X, Z, W, D.
WATER_BOUNDS = np.array([[248,-660,400,240],[-120,-166,240,150],
                         [619,-147,183,134],[-24,-689,48,48]])
WATER_TILES = np.array([[0,0,1024,512],[0,512,512,512],
                        [512,512,512,384],[512,896,128,128]])


def water_uv(points):
    x,z = points[:,0],points[:,2]
    region = np.select([(x>200)&(z<-420),x>600,z<-600],[0,2,3],1)
    bounds, tile = WATER_BOUNDS[region], WATER_TILES[region]
    return (tile[:,:2]+(points[:,[0,2]]-bounds[:,:2])/bounds[:,2:]*tile[:,2:])/1024


def watermap(kind, color, pos, basis):
    image = Image.new('RGB',(1024,1024),'#497e84')
    rng = np.random.default_rng(192)
    for bounds,tile in zip(WATER_BOUNDS,WATER_TILES):
        left,top,w,h = map(int,tile)
        x0,z0,dx,dz = bounds
        u,v = np.meshgrid(np.linspace(x0,x0+dx,w),np.linspace(z0,z0+dz,h))
        depth = np.zeros_like(u)
        for i in np.flatnonzero((color==0x265d6e)&(kind==1)):
            x,y,z = pos[i]
            if not (x0<x<x0+dx and z0<z<z0+dz):
                continue
            rx,_,rz = np.linalg.norm(basis[i],axis=1)/2
            edge = 1-np.hypot((u-x)/rx,(v-z)/rz)
            depth = np.maximum(depth,edge*min(rx,rz))
        if top==0:
            edge = np.hypot((u-531)/16,(v+552)/12)-1
            depth = np.minimum(depth,np.maximum(0,edge*12))
        def waves(width,height):
            noise = rng.normal(128,26,(height,width)).astype('uint8')
            return (np.asarray(Image.fromarray(noise).resize((w,h)),dtype='f')-128)/26
        variation = waves(18,11)*4.8 + waves(w//7,h)*5.8 + waves(w//14,h//6)*3.2
        shallow = np.exp(-depth/6)
        reflection = np.clip((waves(w//5,h)-1.15)*16,0,32)
        colors = np.array([53,114,129])+shallow[:,:,None]*[40,37,11]
        pixels = colors+(variation+reflection)[:,:,None]
        image.paste(Image.fromarray(pixels.clip(0,255).astype('uint8')),(left,top))
    # Short shadows at the bridges anchor the decks to the water.
    draw = ImageDraw.Draw(image,'RGBA')
    for path,width in [([(403,-611),(403,-529)],16), ([(710,-101),(710,-59)],13),
                       ([(623,-557),(601,-557),(586,-543),(566,-543),(555,-552),(546,-552)],13)]:
        points = np.array([[x+1.,0,z-.8] for x,z in path])
        draw.line([tuple(xy) for xy in water_uv(points)*1024],fill=(19,61,60,128),width=width)
    data = BytesIO()
    image.save(data,format='JPEG',quality=87,optimize=True)
    return data.getvalue()


class Model:
    def __init__(self):
        self.groups = defaultdict(list)
        self.buf = bytearray()
        self.doc = dict(asset=dict(version="2.0",generator="稷下漫步 · SDUT campus snapshot"),
                        scenes=[dict(nodes=[])],scene=0,nodes=[],meshes=[],accessors=[],
                        bufferViews=[],materials=[])

    def view(self, data):
        views = self.doc['bufferViews']
        views.append(dict(buffer=0,byteOffset=len(self.buf),byteLength=len(data)))
        self.buf.extend(data)
        self.buf.extend(bytes(-len(self.buf)%4))
        return len(views)-1

    def accessor(self, a, dtype, semantic):
        a = a.astype(dtype,copy=False)
        size = a.shape[1] if a.ndim==2 else 1
        elem = dict(bufferView=self.view(a.tobytes()),count=len(a),
                    componentType={'<f4':5126,'<u2':5123,'<u4':5125,'u1':5121}[dtype],
                    type='VEC'+str(size) if size>1 else 'SCALAR')
        self.doc['bufferViews'][-1]['target'] = 34963 if semantic=='indices' else 34962
        if semantic=='POSITION':
            elem.update(min=a.min(0).tolist(),max=a.max(0).tolist())
        if dtype=='u1': elem['normalized']=True
        self.doc['accessors'].append(elem)
        return len(self.doc['accessors'])-1

    def add(self, key, vertices, normals, colors, faces):
        self.groups[key].append((vertices.reshape(-1,3),normals.reshape(-1,3),
                                 colors.reshape(-1,3),faces.reshape(-1,3)))

    def materials(self, texture, water):
        self.doc.update(images=[dict(bufferView=self.view(tex),mimeType='image/jpeg') for tex in [texture, water]],
                        textures=[dict(source=0),dict(source=1)])
        for name, rough, metal in [('石材与设施',.84,0),('树冠与地形',.94,0),
                                   ('铺装与草坪',.89,0),('水面',.27,.12),('幕墙',.32,.08)]:
            mat = dict(roughnessFactor=rough,metallicFactor=metal)
            if name=='铺装与草坪': mat['baseColorTexture']=dict(index=0)
            if name=='水面': mat['baseColorTexture']=dict(index=1)
            self.doc['materials'].append(dict(name=name,pbrMetallicRoughness=mat))

    def save(self, output):
        count = 0
        for (region,material),chunks in self.groups.items():
            offset = 0
            indices = []
            for v,n,c,i in chunks:
                indices.append(i+offset)
                offset += len(v)
            v,n,c = (np.concatenate(col) for col in list(zip(*chunks))[:3])
            i = np.concatenate(indices).ravel()
            assert np.isfinite(v).all() and np.isfinite(n).all() and i.max()<len(v)
            assert np.allclose(np.linalg.norm(n,axis=1),1,atol=.001)
            rgba = np.column_stack([np.round(255*np.clip(c,0,1)),np.full(len(c),255)])
            attrs = dict(POSITION=self.accessor(v.astype(float).round(4),'<f4','POSITION'),
                         NORMAL=self.accessor(n.round(5),'<f4','NORMAL'),
                         COLOR_0=self.accessor(rgba,'u1','COLOR_0'))
            if material in [2,3]:
                uv = water_uv(v) if material==3 else (v[:,[0,2]]-ORIGIN)/EXTENT
                attrs['TEXCOORD_0'] = self.accessor(uv,'<f4','TEXCOORD_0')
            index = self.accessor(i,'<u2' if offset<65536 else '<u4','indices')
            name = region+' · '+self.doc['materials'][material]['name']
            self.doc['scenes'][0]['nodes'].append(len(self.doc['nodes']))
            self.doc['nodes'].append(dict(name=name,mesh=len(self.doc['meshes'])))
            self.doc['meshes'].append(dict(primitives=[dict(attributes=attrs,indices=index,material=int(material))]))
            count += len(i)//3
        self.doc['buffers'] = [dict(byteLength=len(self.buf))]
        meta = json.dumps(self.doc,ensure_ascii=False,separators=(',',':')).encode()
        meta += b' '*(-len(meta)%4)
        total = 28+len(meta)+len(self.buf)
        output.write_bytes(struct.pack('<4sIII4s',b'glTF',2,total,len(meta),b'JSON')+
                           meta+struct.pack('<I4s',len(self.buf),b'BIN\0')+self.buf)
        print(len(self.groups),'objects', count,'triangles',total,'bytes')


def terrain(model):
    with open(BUILD/'terrain.bin','rb') as f:
        while header:=f.read(8):
            nv, ni = struct.unpack('<II',header)
            pos = np.fromfile(f,'<f4',nv*3).reshape(-1,3)
            normals = np.fromfile(f,'<f4',nv*3).reshape(-1,3)
            faces = np.fromfile(f,'<u4',ni).reshape(-1,3)[:,::-1]
            assert normals[:,1].mean()>.8
            tint = rgb(0x729450)*(.82+.27*np.clip(pos[:,1:2]/6,0,1))
            model.add(('稷下湖山体',1),pos,unit(normals),tint,faces)


def shore_rings(model, kind, pos, size, flat, material, segments, base, cells):
    # The game stacks discs a centimetre apart. Keep only the exposed annuli in
    # the snapshot, so distant cameras cannot see paving through lake surfaces.
    layers = defaultdict(list)
    for i in np.flatnonzero((kind==1)&flat&(material>=2)&(material<=3)&(segments==52)):
        layers[tuple(pos[i,[0,2]])].append(i)
    top = pos[:,1]+size[:,1]*.5
    replaced = np.zeros(len(pos),dtype=bool)
    for group in layers.values():
        group.sort(key=lambda i:top[i])
        for i, j in zip(group,group[1:]):
            if segments[i]!=segments[j] or not np.all(size[i,[0,2]]>size[j,[0,2]]):
                continue
            count = segments[i]
            a = np.arange(count)*(-2*np.pi/count)
            rim = np.column_stack([np.cos(a),np.ones(count),np.sin(a)])*.5
            v = np.vstack([rim*size[i]+pos[i],rim*(size[j]-[.08,0,.08])+pos[j]])
            v[:,1] = top[i]
            k = np.arange(count)
            m = (k+1)%count
            f = np.vstack([np.column_stack([k,m,k+count]),np.column_stack([m,m+count,k+count])])
            model.add((area_name(cells[i]),material[i]),v,np.tile([0,1,0],(len(v),1)),
                      np.tile(base[i],(len(v),1)),f)
            replaced[i] = True
    return replaced


def area_name(cell):
    return ['北','中','南'][cell//4]+['西区','教学区','东区','东侧'][cell%4]


def build():
    model = Model()
    kind, color, pos, basis = batches()
    model.materials(lightmap(kind,pos,basis),watermap(kind,color,pos,basis))
    terrain(model)
    for v,n,f,tone in pavilion():
        model.add((area_name(6),0),v,n,np.tile(rgb(tone),(len(v),1)),f)
    model.add(('西校区',2),np.array([[-765,-.018,-1150],[1305,-.018,-1150],
                                   [1305,-.018,390],[-765,-.018,390]]),
              np.tile([0.,1.,0.],(4,1)),np.tile(rgb(0x88a962),(4,1)),np.array([[0,2,1],[0,3,2]]))
    size = np.linalg.norm(basis,axis=2)
    cells = np.digitize(pos[:,0],[-180,207,684])+4*np.digitize(pos[:,2],[-680,-122])
    material = np.select([kind>=6,color==0x265d6e,np.isin(color,[0x345467,0x245465]),
                          (pos[:,1]<.245)&(size[:,1]<.5)], [1,3,4,2],0)
    cells[material==3] = 0
    segments = np.where(kind==1,np.where(size.max(1)>16,52,12),7)
    # Split painted surfaces from raised decks in the batch keys.
    flat = (size[:,1]<.12)&(np.abs(basis[:,1,1]-size[:,1])<1e-5)
    base = rgb(color)
    base[color==0x265d6e] = 1.
    base[color==0x75a45e] = rgb(0x80a057)
    replaced = shore_rings(model,kind,pos,size,flat,material,segments,base,cells)
    for cell, mat, k, seg, thin in sorted(set(zip(cells,material,kind,segments,flat))):
        keep = (cells==cell)&(material==mat)&(kind==k)&(segments==seg)&(flat==thin)
        keep &= ~replaced
        if not keep.any(): continue
        name = area_name(cell)
        if mat==3: name='西校区'
        center, transforms, tint = pos[keep], basis[keep], base[keep].copy()
        if mat==4:
            light = np.clip(center[:,1:2]/24.,0,1)
            tint = tint*(.72+.34*light) + rgb(0x446785)*(.24+light*.56)
        if k>=6:
            shapes = trees(k)
            tint *= (.87+.14*np.sin(center[:,0:1]))*.96
        elif k==0:
            shapes = [(box(),None)]
        elif k==2:
            shapes = [(crown(6),None)]
        else:
            shapes = [(cylinder(seg),None)]
        for (v,n,i), override in shapes:
            # Only the top face of paint, paving and water is visible. Keep
            # raised decks, curbs and steps three-dimensional.
            if mat in (2,3) and k in (0,1,3) and thin:
                up = n[:,1]>.99
                visible = up[i].all(axis=1)
                i = np.cumsum(up)[i[visible]]-1
                v, n = v[up], n[up]
            world = v@transforms + center[:,None,:]
            normals = unit(n@np.linalg.inv(transforms).transpose(0,2,1))
            colors = np.broadcast_to(override if override is not None else tint[:,None,:],world.shape).copy()
            if mat==1 and override is None:
                colors *= (1.+normals[:,:,1:2]*.35)
            if mat==0:
                colors *= (.79+.21*np.clip(world[:,:,1:2]/4,0,1))
            faces = i + np.arange(len(center))[:,None,None]*len(v)
            model.add((name,mat),world,normals,colors,faces)
    model.save(BUILD/'SDUT-Campus.glb')


if __name__=='__main__':
    build()
