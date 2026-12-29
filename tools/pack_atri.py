"""Pack an exported ATRI GLB with standard glTF normalized attributes.
Usage: python tools/pack_atri.py input.glb Godot/art/Atri.glb (requires NumPy).
Never rewrite the artist's .blend. Geometry and animation samples are unchanged.
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np


def pack(origin, dest):
    assert origin.resolve() != dest.resolve()
    with origin.open('rb') as fp:
        magic, version, length, json_size, tag = struct.unpack('<4sIII4s', fp.read(20))
        assert (magic, version, tag) == (b'glTF', 2, b'JSON')
        glb = json.loads(fp.read(json_size))
        binary_size, tag = struct.unpack('<I4s', fp.read(8))
        assert tag == b'BIN\0'
        source = fp.read(binary_size)
    views = glb['bufferViews']
    access = glb['accessors']
    # These meshes were exported as tightly packed, non-interleaved streams.
    chunks = [source[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']] for v in views]
    for mesh in glb['meshes']:
        for prim in mesh['primitives']:
            for attribute in ('COLOR_0','WEIGHTS_0'):
                a = access[prim['attributes'][attribute]]
                view = a['bufferView']
                assert a['componentType'] == 5126 and a.get('byteOffset',0)==0
                assert 'byteStride' not in views[view]
                val = np.frombuffer(chunks[view], '<f4').reshape((a['count'],-1))
                assert np.isfinite(val).all()
                if attribute=='WEIGHTS_0':
                    assert np.allclose(val.sum(1), 1., atol=1.e-4)
                    # Largest remainder rounding keeps all four weights summing to 255.
                    scaled = val / val.sum(1,keepdims=True) * 255.
                    data = np.floor(scaled).astype(np.int32)
                    missing = 255-data.sum(1)
                    order = np.argsort(data-scaled,axis=1)
                    for j in range(4):
                        rows = np.flatnonzero(missing>j)
                        data[rows,order[rows,j]]+=1
                    assert (data.sum(1)==255).all() and (data>=0).all()
                    data=data.astype('u1')
                else:
                    data=np.rint(np.clip(val,0.,1.)*255.).astype('u1')
                    if data.shape[1]==3:
                        data=np.column_stack((data,np.full(a['count'],255,dtype='u1')))
                chunks[view]=data.tobytes()
                a.update(componentType=5121,normalized=True,type='VEC4')
    # Drop redundant identity scale tracks only if every action uses unit scale.
    def identity(anim, ch):
        if ch['target']['path']!='scale':return False
        output=anim['samplers'][ch['sampler']]['output']
        return np.allclose(np.frombuffer(chunks[access[output]['bufferView']],'<f4'),1.,atol=1e-6)
    if all(identity(anim,ch) for anim in glb['animations'] for ch in anim['channels'] if ch['target']['path']=='scale'):
        for anim in glb['animations']:
            channels=[ch for ch in anim['channels'] if ch['target']['path']!='scale']
            anim['samplers']=[anim['samplers'][ch['sampler']] for ch in channels]
            anim['channels']=channels
            for j,ch in enumerate(channels):ch['sampler']=j
    output = bytearray()
    for v,chunk in zip(views,chunks):
        v.update(byteOffset=len(output),byteLength=len(chunk))
        output.extend(chunk)
        output.extend(bytes(-len(output)%4))
    glb['buffers'][0]['byteLength']=len(output)
    data=json.dumps(glb,ensure_ascii=False,separators=(',',':')).encode()
    data+=b' '*(-len(data)%4)
    with dest.open('wb') as fp:
        fp.write(struct.pack('<4sIII4s',magic,2,len(data)+len(output)+28,len(data),b'JSON'))
        fp.write(data)
        fp.write(struct.pack('<I4s',len(output),b'BIN\0'))
        fp.write(output)
    print('ATRI',length,'->',dest.stat().st_size,'bytes')


if __name__=='__main__':
    pack(Path(sys.argv[1]),Path(sys.argv[2]))
