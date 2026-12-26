"""Indexed glTF primitives, right handed with Y up. All sizes are full spans."""
import numpy as np


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-10)


def rgb(code):
    c = ((np.asarray(code, dtype=np.uint32)[..., None] >> np.array([16, 8, 0])) & 255) / 255.
    return np.where(c <= .04045, c/12.92, ((c+.055)/1.055)**2.4)


def box():
    v, n, faces = [], [], []
    for axis in range(3):
        for sign in (1, -1):
            k = len(v)
            for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                v.append(np.roll([sign, x*sign, y], axis))
                n.append(np.roll([sign, 0, 0], axis))
            faces.extend([[k, k+1, k+2], [k, k+2, k+3]])
    return np.array(v)*.5, np.array(n), np.array(faces)


def cylinder(segments):
    a = np.arange(segments)*(-2*np.pi/segments)
    ring = np.column_stack([np.cos(a), np.zeros(segments), np.sin(a)])
    bottom, top = ring-[0, 1, 0], ring+[0, 1, 0]
    v = np.vstack([bottom, top, bottom, top, [0,-1,0], [0,1,0]])*.5
    n = np.vstack([ring, ring, bottom-ring, top-ring, [0,-1,0], [0,1,0]])
    faces = []
    for i in range(segments):
        j = (i+1) % segments
        faces.extend([[i, j, j+segments], [i, j+segments, i+segments]])
        # A centre fan prevents nearly collinear slivers at the water line.
        faces.extend([[4*segments, 2*segments+j, 2*segments+i],
                      [4*segments+1, 3*segments+i, 3*segments+j]])
    return v, n, np.array(faces)


def crown(segments, seed=None):
    a = np.arange(segments)*(-2*np.pi/segments)
    rings = []
    rng = np.random.default_rng(seed)
    for y in (-.44, .45):
        ring = np.column_stack([np.cos(a)*.89, np.full(segments, y), np.sin(a)*.89])
        if seed is not None:
            ring *= rng.uniform(.77, 1.21, ring.shape)
        rings.append(ring)
        a += 1.6/segments
    v = np.vstack([*rings, [0, -1, 0], [0, 1, 0]])
    f = []
    for i in range(segments):
        j = (i+1) % segments
        f.extend([[i,j,i+segments], [j,j+segments,i+segments],
                  [2*segments,j,i], [2*segments+1,i+segments,j+segments]])
    return v*.5, unit(v), np.array(f)


def trees(kind):
    # The same transform and species as in Grove, with clumps instead of leaf cards.
    v, n, f = cylinder(4)
    yield (v*[.052,.67,.052]+[0,.335,0], n, f), rgb(0x644936)
    width = [.72,.83,.64,.72,.64,.75,.50][kind-6]
    for j in range(3):
        theta = j*2.4+kind
        pos = [np.cos(theta)*width*.165, .53+.142*j, np.sin(theta)*width*.165]
        size = [width*.79,.46 if kind != 12 else .57,width*.77]
        v, n, f = crown(4, 13*kind+j)
        yield (v*size+pos, unit(n/size), f), None


def signs():
    # Small stroke drawings made specifically for the static snapshot. Coordinates
    # use a 10x10 grid with top-left origin. No fonts or scanned logos are embedded.
    strokes = {
        "山": "5059 12188882",
        "东": "0292 401585 535949 3719 6789",
        "理": "0131 0434 2127 0837 4181854541 436383 6169 477787 3999",
        "工": "1181 5159 0999",
        "大": "0494 5054442909 547899",
        "学": "1022 4052 8163 05039395 257557 077797 575939",
        "逸": "0112 0313183999 5023 417153 3383853533 535537 65688998 7687",
        "夫": "1282 0595 50553819 557899",
        "图": "0090990900 4123 32725526 335576 4556 3758",
        "书": "127275 05959878 4049 8192",
        "馆": "2004 123224 242938 6071 43429293 5484865659797757",
        "I": "2181 5159 2989", "S": "812112142585887919", "D": "11196987736111",
        "U": "111729798781", "T": "1191 5159", "♥": "5904132142536271839459"
    }
    for word, x, y, z, step, h, tint in [
        ("山东理工大学",710,15.4,311.08,5.2,2.08,0xffce68),
        ("逸夫图书馆",0,14,-3.04,2.92,2.1,0xffcf72),
        ("I♥SDUT",0,1.52,36.04,2.23,2.24,0xfff5dd)
    ]:
        for i, char in enumerate(word):
            dx = (i-(len(word)-1)/2)*step
            depth = z+(.0046*dx*dx if x==710 else 0)
            for stroke in strokes[char].split():
                pts = np.array(list(stroke), dtype=float).reshape(-1,2)
                pts = (pts-5)*[.1*h,-.1*h]+[x+dx,y]
                for a,b in zip(pts,pts[1:]):
                    u,v = b-a
                    w = .072*h
                    length = np.hypot(u,v)
                    if length < .001:
                        continue
                    scale = 1+w*.58/length
                    basis = [[u*scale,v*scale,0],[-v*w/length,u*w/length,0],[0,0,.11]]
                    yield [*((a+b)*.5), depth], basis, 0xe12b42 if char=="♥" else tint


def pavilion():
    """Small original octagonal pavilion for the static scene, facing the promenade."""
    origin = np.array([435.,0.,-432.])
    angle = np.pi/8 - np.arange(8)*np.pi/4
    radial = np.column_stack([np.cos(angle),np.zeros(8),np.sin(angle)])
    red, slate, stone = 0x9d4331, 0x334c62, 0xd6ccbc

    def pillar(center, width, height, color, segments=8):
        v,n,f = cylinder(segments)
        return v*[width,height,width]+center+origin,n,f,color

    yield pillar([0,.14,0],10.1,.28,stone)
    for j, direction in enumerate(radial):
        yield pillar(direction*4.08+[0,2.29,0],.38,4.22,red)
        yield pillar(direction*4.08+[0,.51,0],.59,.55,stone)
        yield pillar(direction*4.08+[0,4.05,0],.74,.55,0x426b6f)
        nxt = radial[(j+1)%8]
        side = unit(nxt-direction)
        mid = unit(nxt+direction)
        v,n,f = box()
        basis = np.array([side,[0,1,0],mid])
        yield (v*[3.23,.46,.36])@basis+mid*3.77+[0,4.34,0]+origin,n@basis,f,red
        if j%2:
            for y in [.62,1.21]:
                yield (v*[3.2,.15,.18])@basis+mid*3.77+[0,y,0]+origin,n@basis,f,red

    # Radial slope and corner lift vary independently along each eave.
    rings = []
    t = np.arange(6)[:,None]/6
    rays = ((1-t)*radial[:,None,:]+t*np.roll(radial,-1,axis=0)[:,None,:]).reshape(-1,3)
    for radius,y,lift in [(5.96,4.26,.85),(6.04,4.51,.85),(4.4,4.86,.47),
                           (2.67,5.37,.2),(1.43,6.,.06),(.16,7.4,0.)]:
        points = rays*radius
        points[:,1] = y+np.tile(lift*(t[:,0]*2-1)**2,8)
        rings.append(points)
    for i,(outer,inner) in enumerate(zip(rings,rings[1:])):
        v = np.stack([outer,np.roll(outer,-1,axis=0),np.roll(inner,-1,axis=0),inner],axis=1)
        n = unit(np.cross(v[:,1]-v[:,0],v[:,3]-v[:,0]))
        f = np.arange(len(v))[:,None,None]*4+np.array([[0,1,2],[0,2,3]])
        yield v.reshape(-1,3)+origin,n.repeat(4,axis=0),f.reshape(-1,3),slate if i else 0x497b83
    yield pillar([0,4.47,0],10.7,.09,slate)
    yield pillar([0,7.52,0],.49,.69,0xd8a34e)
