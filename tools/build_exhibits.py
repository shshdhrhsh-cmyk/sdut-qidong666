"""Run from repo root in Blender 4.3.2. Axles along X, noses along -Y, metres."""
import bpy
import bmesh
from math import radians, tau, sin, cos, copysign
from mathutils import Vector
from pathlib import Path

root = Path.cwd()
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = 24
paint = {}


def color(key, rgb, metal=0.0, rough=.38):
    m = bpy.data.materials.new(key)
    m.use_nodes = True
    c = [((x/255+.055)/1.055)**2.4 for x in bytes.fromhex(rgb)] + [1.]
    m.diffuse_color = c
    bs = m.node_tree.nodes.get("Principled BSDF")
    for k, v in [("Base Color", c), ("Metallic", metal), ("Roughness", rough)]:
        bs.inputs[k].default_value = v
    paint[key] = m


color("Ivory", "f6e7be", .14, .28)
color("Peacock", "147579", .26, .23)
color("Glass", "254751", .36, .135)
color("Chrome", "d9dfde", .68, .22)
color("Rubber", "25282b", 0, .75)
color("Trim", "303e41", .24)
color("Saddle", "ad5233", 0, .55)
color("Tomato", "da4830", .19, .23)
color("Honey", "efa02c", .18)
color("Pearl", "fff8c6", .14)
color("Ruby", "c5281f", .14)
color("Spruce", "784626", .1)


color("Tread", "393b3d", 0, .8)
for key,opacity in [("Glass",.46)]:
    surface = paint[key]
    surface.surface_render_method = "BLENDED"
    surface.node_tree.nodes.get("Principled BSDF").inputs["Alpha"].default_value = opacity
for key, energy in [("Pearl",.55), ("Ruby",.18)]:
    bs = paint[key].node_tree.nodes.get("Principled BSDF")
    bs.inputs["Emission Color"].default_value = paint[key].diffuse_color
    bs.inputs["Emission Strength"].default_value = energy


def start(name):
    global group
    group = bpy.data.collections.new(name)
    scene.collection.children.link(group)
    bpy.context.view_layer.active_layer_collection = bpy.context.view_layer.layer_collection.children[name]


def finish(name, mat, smooth=True, bevel=0):
    obj = bpy.context.object
    obj.name = name
    obj.data.materials.append(paint[mat])
    if bevel:
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        fillet = obj.modifiers.new("Soft edge", "BEVEL")
        fillet.width, fillet.segments = bevel, 4
        fillet.harden_normals = True
        obj.modifiers.new("Panel normals", "WEIGHTED_NORMAL")
    if smooth:
        for face in obj.data.polygons:
            face.use_smooth = True
    return obj


def case(name, xyz, size, mat, bevel=.02):
    bpy.ops.mesh.primitive_cube_add(size=1, location=xyz)
    bpy.context.object.scale = size
    return finish(name, mat, False, bevel)


def oval(name, xyz, size, mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12 if max(size)<.075 else 32, ring_count=6 if max(size)<.075 else 16, location=xyz)
    bpy.context.object.scale = size
    return finish(name, mat)


def rod(name, a, b, r, mat, count=16):
    v = Vector(b)-Vector(a)
    bpy.ops.mesh.primitive_cylinder_add(vertices=count, radius=r, depth=v.length,
                                      location=(Vector(a)+Vector(b))*.5)
    obj = finish(name, mat)
    obj.rotation_euler = v.to_track_quat('Z', 'Y').to_euler()
    for face in obj.data.polygons:
        face.use_smooth = len(face.vertices) == 4
    return obj


def line(name, pts, r, mat):
    for a, b in zip(pts, pts[1:]):
        rod(name, a, b, r, mat)


def skin(name, rings, mat, smooth=True):
    n = len(rings[0])
    vertices = sum(rings, [])
    faces = [list(range(n)), list(range(len(vertices)-n, len(vertices)))]
    for i in range(len(rings)-1):
        for j in range(n):
            a, b = i*n+j, i*n+(j+1)%n
            faces.append((a,b,b+n,a+n))
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices, [], faces)
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(data)
    bm.free()
    obj = bpy.data.objects.new(name, data)
    group.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    return finish(name, mat, smooth)


def curve(u, p):
    return copysign(abs(u)**p,u)


def hull(name, rows, mat, p=.62):
    rings = []
    for y, z, w, h in rows:
        rings.append([(w*curve(cos(i*tau/48),p), y, z+h*curve(sin(i*tau/48),p))
                      for i in range(48)])
    return skin(name, rings, mat)


def wheel(x,y,z,r,accent):
    tread(x,y,z,r)
    s = 1 if x>0 else -1
    for off, major, minor, mat in [(0,.72,.28,"Rubber"),(.247,.77,.05,"Ivory"),
                                    (.223,.55,.047,"Chrome")]:
        bpy.ops.mesh.primitive_torus_add(major_radius=major*r, minor_radius=minor*r,
            major_segments=48, minor_segments=12, location=(x+s*r*off,y,z),
            rotation=(0,tau/4,0))
        finish("Tyre trim",mat)
    rod("Wheel rim",(x-s*.23*r,y,z),(x+s*.24*r,y,z),.56*r,accent,48)
    oval("Polished cap",(x+s*r*.23,y,z),(.17*r,.37*r,.37*r),"Chrome")
    for j in range(10):
        a = j*tau/10
        oval("Vent",(x+s*r*.24,y+.45*r*sin(a),z+.45*r*cos(a)),(.02*r,.065*r,.065*r),"Trim")


def tourer():
    start("01 Coast • electric tourer")
    hull("Lower body",[(-2.04,.57,.56,.11),(-1.98,.57,.79,.2),(-1.79,.57,.9,.25),
        (-1.39,.57,.921,.26),(-.52,.55,.895,.26),(.59,.55,.9,.26),
        (1.39,.57,.93,.27),(1.89,.58,.88,.22),(2,.6,.73,.12)],"Peacock",.38)
    hull("Enamel belt",[(-2.02,.764,.61,.02),(-1.87,.79,.83,.085),(-1.3,.8,.90,.128),
        (-.62,.82,.89,.14),(.61,.84,.89,.11),(1.53,.826,.9,.1),(1.94,.79,.78,.06)],"Ivory")
    hull("Bonnet",[(-2.025,.78,.48,.015),(-1.85,.855,.59,.069),(-1.29,.9,.6,.085),
        (-.65,.91,.63,.082)],"Peacock")
    case("Cabin liner",(0,.28,.97),(1.47,1.66,.12),"Trim",.06)
    for x in [-.365,.365]:
        case("Leather bucket",(x,.58,1.12),(.608,.225,.61),"Saddle",.105).rotation_euler.x=-.16
        case("Headrest",(x,.63,1.445),(.36,.16,.16),"Saddle",.073)
        for i in range(6):
            case("Stitch panel",(x+(i-2.5)*.078,.455,1.16),(.073,.055,.35),"Saddle",.024).rotation_euler.x=-.16
    case("Dash",(0,-.46,1.004),(1.4,.23,.21),"Spruce",.06)
    rod("Column",(-.36,-.45,1),(-.36,-.18,1.16),.039,"Chrome")
    bpy.ops.mesh.primitive_torus_add(major_radius=.16,minor_radius=.017,location=(-.36,-.18,1.16),
                                   rotation=(1.05,0,0))
    finish("Steering wheel","Spruce")
    for s in [-1,1]:
        for y in [-1.29,1.29]:
            wheel(.923*s,y,.339,.339,"Peacock")
            arc = [(s*.962,y+.39*cos(a*tau/40),.36+.39*sin(a*tau/40)) for a in range(21)]
            line("Fender lip",arc,.017,"Chrome")
            oval("Wheel shoulder",(s*.764,y,.736),(.213,.67,.207),"Peacock")
        line("Belt moulding",[(s*x,y,z) for x,y,z in [(.83,-1.8,.71),(.925,-1.3,.77),
             (.91,-.61,.76),(.91,.68,.76),(.93,1.3,.77),(.84,1.82,.74)]],.018,"Chrome")
        line("Door inset",[(s*.902,y,z) for y,z in [(-.71,.78),(-.62,.44),(.55,.44),(.68,.78)]],.009,"Trim")
        case("Pull",(s*.92,.48,.696),(.05,.21,.032),"Chrome",.015)
        rod("Rocker",(s*.891,-.82,.35),(s*.891,.82,.35),.028,"Chrome")
        rod("Mirror stalk",(s*.83,-.55,.89),(s*1.02,-.56,1.078),.023,"Chrome")
        oval("Mirror",(s*1.02,-.56,1.08),(.12,.069,.074),"Peacock")
        oval("Mirror glass",(s*1.02,-.51,1.08),(.105,.022,.061),"Chrome")
        for y, rad, mat in [(-1.924,.155,"Chrome"),(-1.951,.126,"Pearl")]:
            oval("Headlamp",(s*.656,y,.756),(rad,.082,rad),mat)
        oval("Indicator",(s*.71,-1.988,.51),(.088,.03,.04),"Honey")
        case("Tail lamp",(s*.62,1.956,.657),(.217,.08,.1),"Ruby",.036)
        rod("Pillar",(s*.77,-.694,.948),(s*.674,-.32,1.492),.03,"Chrome")
    # A framed, tinted windshield with a clear sight line through the open cabin.
    skin("Windscreen", [[(x*w,y+ofs,z) for x,ofs in [(-1,0),(1,0),(1,.018),(-1,.018)]]
            for w,y,z in [(.77,-.694,.948),(.674,-.32,1.492)]],"Glass",False)
    rod("Header",(-.69,-.32,1.493),(.69,-.32,1.493),.028,"Chrome")
    for side in [-1,1]:
        case("Bumper",(0,side*2.01,.415),(1.72,.149,.122),"Chrome",.059)
    case("Intake",(0,-2.047,.613),(.87,.071,.238),"Trim",.035)
    for j in range(-2,3):
        case("Grille",(0,-2.091,.613+j*.039),(.81,.019,.013),"Chrome",.006)
    oval("Badge",(0,-2.114,.62),(.074,.025,.074),"Honey")
    for j in range(5):
        rod("Luggage rack",(-.55,1.21+j*.12,.97),(.55,1.21+j*.12,.97),.018,"Chrome")
    for s in [-1,1]:
        case("Rack support",(s*.49,1.45,.93),(.044,.57,.063),"Chrome")


def wing(rows, mat):
    rings = []
    for x, y, z, chord, height in rows:
        ring = []
        for j in range(32):
            a = j*tau/32
            u = cos(a)
            ring.append((x,y+chord*u,z+height*(sin(a)*(1-.48*u)+.25*(1-u*u))))
        rings.append(ring)
    skin("Airfoil",rings,mat)


def plane():
    start("02 Skylark • sightseeing")
    hull("Fuselage",[(-2.34,1.07,.29,.27),(-2.21,1.07,.43,.4),(-1.85,1.06,.49,.46),
        (-1.24,1.04,.54,.48),(-.54,1,.583,.45),(.31,1,.559,.417),(.97,1.05,.443,.36),
        (1.98,1.15,.26,.237),(2.73,1.24,.15,.15),(3.09,1.27,.08,.086)],"Ivory",.82)
    hull("Cowl",[(-2.40,1.07,.29,.27),(-2.32,1.07,.4,.37),(-2.16,1.07,.459,.43),
                  (-1.89,1.06,.51,.47),(-1.84,1.06,.50,.47)],"Tomato",.86)
    hull("Canopy",[(-1.4,1.39,.4,.01),(-.82,1.584,.51,.352),(-.57,1.56,.546,.428),
               (.31,1.53,.51,.453),(.58,1.49,.453,.386),(1.24,1.38,.308,.023)],"Glass",.49)
    hull("Roof",[(-.84,1.927,.448,.054),(-.58,1.96,.543,.077),(.4,1.922,.53,.092),
                 (.57,1.85,.476,.085),(1.38,1.363,.29,.04)],"Tomato")
    skin("Fin", [[(s*w,y,z) for s,y in [(-1,a),(1,a),(1,b),(-1,b)]]
        for z,a,b,w in [(1.26,1.92,3.05,.069),(1.52,2.26,3.058,.066),
                        (2.24,2.66,3.04,.043),(2.3,2.74,2.982,.039)]],"Tomato",False)
    for s in [-1,1]:
        for z in [1.78,1.92]:
            rod("Tail stripe",(.068*s,2.52,z),(.06*s,3.03,z),.035,"Ivory")
        for v in [[(-1.37,.395,1.42),(-.779,.49,1.949)],
                  [(-.18,.545,1.37),(-.18,.55,1.98)],
                  [(.645,.482,1.375),(.523,.468,1.889)],
                  [(-1.15,.481,1.377),(-.2,.562,1.37),(.66,.477,1.375),(1.22,.284,1.37)]]:
            line("Window frame", [(s*x,y,z) for y,x,z in v], .037, "Ivory")
        for z,r,mat in [(0,.048,"Tomato"),(-.091,.019,"Honey")]:
            line("Coach stripe",[(s*x,y,h+z) for y,x,h in [(-1.89,.49,1.05),(-1.24,.54,1.08),
                (-.54,.58,1.117),(.31,.548,1.14),(.97,.437,1.18),(1.98,.258,1.2),(2.78,.14,1.25)]],r,mat)
        for a,b,mat in [(.0,2.62,"Ivory"),(2.62,2.8,"Tomato"),(2.8,2.96,"Ivory"),(2.96,3.29,"Tomato")]:
            wing([(s*u,-.32+u*.04,2.027+u*.057,.829-.084*u,.109-.011*u) for u in [a,b]],mat)
        wing([(s*3.29,-.188,2.214,.553,.073),(s*3.48,-.165,2.225,.439,.047),
              (s*3.54,-.15,2.22,.2,.012)],"Tomato")
        wing([(0,2.65,1.28,.5,.06),(1.15*s,2.77,1.32,.31,.04),
              (1.26*s,2.82,1.32,.17,.017)],"Tomato")
        for y in [-.73,.01]:
            rod("Wing brace",(s*.477,-.47,.81),(s*2.21,y,2.136),.032,"Chrome")
        oval("Wingtip light",(s*3.53,-.24,2.23),(.04,.073,.032),"Ruby" if s<0 else "Peacock")
        for y in [-.73,.38]:
            rod("Undercarriage",(s*.39,y,.77),(s*.84,.07,.255),.041,"Trim")
        wheel(.86*s,.07,.25,.25,"Tomato")
        oval("Spat",(.86*s,.08,.334),(.147,.388,.126),"Tomato")
        oval("Air inlet",(s*.249,-2.384,1.078),(.109,.048,.063),"Trim")
        for j in range(4):
            case("Cowl vent",(s*(.461+j*.012),-2.149+j*.067,1.07),(.02,.03,.158),"Trim",.009)
    rod("Front strut",(0,-1.75,.71),(0,-1.87,.188),.049,"Chrome")
    wheel(0,-1.87,.192,.192,"Tomato")
    oval("Nose spat",(0,-1.858,.268),(.117,.283,.112),"Tomato")
    rod("Hub",(0,-2.58,1.07),(0,-2.37,1.07),.124,"Trim")
    for s in [-1,1]:
        oval("Wood prop",(s*.383,-2.516,1.07+s*.32),(.098,.039,.54),"Spruce").rotation_euler.y=.875
        oval("Bright tip",(s*.737,-2.516,1.07+s*.615),(.053,.036,.073),"Honey").rotation_euler.y=.875
    oval("Spinner",(0,-2.602,1.07),(.166,.193,.166),"Chrome")


def ring(name, xyz, major, minor, mat, rotation):
    bpy.ops.mesh.primitive_torus_add(major_radius=major, minor_radius=minor,
        major_segments=40, minor_segments=8, location=xyz, rotation=rotation)
    return finish(name, mat)


def tread(x,y,z,r):
    """One indexed mesh per tyre, with alternating diagonal shoulder grooves."""
    verts, faces = [], []
    for i in range(56):
        for side in (-1,1):
            start = len(verts)
            for offset in (.012,.094,.173):
                depth = .72+(.28**2-offset**2)**.5
                for u in (0,.72):
                    for h in (-.012,.012):
                        t = (i+u+offset*1.96)*tau/56
                        verts.append((x+side*r*offset,y+r*(depth+h)*cos(t),z+r*(depth+h)*sin(t)))
            for section in range(2):
                k = start+section*4
                for a,b in [(0,1),(1,3),(3,2),(2,0)]:
                    faces.append((k+a,k+b,k+b+4,k+a+4))
            faces.extend([tuple(start+j for j in (0,2,3,1)),tuple(start+j for j in (8,9,11,10))])
    data = bpy.data.meshes.new("Tread")
    data.from_pydata(verts,[],faces)
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(data)
    bm.free()
    obj = bpy.data.objects.new("Moulded tyre",data)
    group.objects.link(obj)
    obj.data.materials.append(paint["Tread"])


def car_trim():
    for side in [-1,1]:
        x = .656*side
        ring("Headlamp retaining ring",(x,-2.005,.756),.132,.016,"Chrome",(tau/4,0,0))
        ring("Amber reflector",(x,-2.021,.756),.083,.006,"Honey",(tau/4,0,0))
        for i in range(-3,4):
            a = .104*(1-(i/4)**2)**.5
            rod("Diffuser flute",(x+i*.026,-2.031,.756-a),(x+i*.026,-2.031,.756+a),.003,"Chrome",8)
        for y in [-1.29,1.29]:
            ring("Sidewall bead",(1.006*side,y,.339),.227,.004,"Tread",(0,tau/4,0))
            for j in range(5):
                a = j*tau/5
                v = (y+.087*sin(a),.339+.087*cos(a))
                rod("Hub bolt",(side*1.022,*v),(side*1.051,*v),.012,"Trim",6)
        line("Shoulder piping",[(side*x,y,z) for x,y,z in [(.59,-1.888,.82),(.65,-1.2,.892),(.69,-.7,.916)]],.008,"Chrome")
        rod("Glass seal",(side*.745,-.664,.95),(side*.65,-.299,1.46),.014,"Rubber")
        line("Wiper",[(side*.41,-.722,.959),(side*.349,-.647,1.04),(side*.075,-.65,1.04)],.009,"Trim")
        rod("Blade",(side*.568,-.648,1.04),(side*.105,-.648,1.04),.014,"Rubber")
        for j in range(3):
            case("Rear lens segment",(side*(.553+.066*j),2.002,.658),(.054,.018,.075),"Honey" if j==2 else "Ruby",.008)
        for offset in (-.22,.22):
            case("Seat piping",(side*.365+offset,.429,1.17),(.01,.012,.306),"Ivory",.004).rotation_euler.x=-.16
    for j in [-1,0,1]:
        x = -.365+j*.144
        ring("Instrument bezel",(x,-.34,1.081),.058,.005,"Chrome",(tau/4,0,0))
        rod("Instrument",(x,-.36,1.081),(x,-.336,1.081),.053,"Trim",24)
        rod("Dial pointer",(x,-.334,1.081),(x+.033,-.334,1.108),.004,"Pearl")
    for a in [0,tau/3,-tau/3]:
        rod("Wheel spoke",(-.36,-.18,1.16),(-.36+.16*sin(a),-.18+.08*cos(a),1.16+.137*cos(a)),.017,"Chrome")
    case("Centre console",(0,.19,1.044),(.144,.575,.125),"Saddle",.035)
    rod("Selector",(0,.06,1.08),(0,.1,1.219),.014,"Chrome")
    oval("Selector knob",(0,.1,1.22),(.043,.045,.039),"Spruce")
    for i in range(2):
        line("Bonnet line",[(.027*(2*i-1),y,z) for y,z in [(-1.994,.821),(-1.84,.929),(-1.29,.99),(-.65,.998)]],.006,"Chrome")


def plane_trim():
    for s in [-1,1]:
        # Flush service panels following the taper of the hull.
        for y,z,w,h in [(-1.85,1.06,.5,.47),(-1.24,1.04,.54,.48),(.97,1.05,.443,.36),(1.98,1.15,.26,.237)]:
            points = [(s*(w+.004)*curve(cos(t*.095),.82),y,z+(h+.004)*curve(sin(t*.095),.82))
                      for t in range(-11,10)]
            line("Panel joint",points,.005,"Trim")
            for px,py,pz in points[::3]:
                oval("Fastener",(px,py+.029,pz),(.009,.011,.011),"Chrome")
        line("Cabin door",[(s*x,y,z) for x,y,z in [(.533,-1.24,1.12),(.546,-1,.914),
             (.539,-.56,.797),(.5,.28,.803),(.508,.545,1.014),(.479,.545,1.35)]],.007,"Trim")
        case("Door handle",(.547*s,.284,1.22),(.04,.144,.033),"Chrome",.013)
        case("Seat shell",(.244*s,.131,1.539),(.355,.158,.489),"Saddle",.073).rotation_euler.x=-.12
        case("Head support",(.244*s,.172,1.796),(.242,.117,.158),"Saddle",.045)
        for edge in [-.08,.08]:
            line("Seat harness",[(.244*s+edge,.08,1.756),(.244*s+edge,.031,1.6),(.244*s,.012,1.427)],.017,"Trim")
        for x in [.78,1.32,1.86,2.4]:
            rod("Underwing rib",(s*x,-.91+x*.13,2.003+.057*x),(s*x,.389-.045*x,2.014+.057*x),.009,"Ivory")
        line("Wing edge",[(s*x,-.32+x*.04-(.829-.084*x),2.027+x*.057) for x in [.42,2.62,3.28]],.011,"Chrome")
        rod("Fin seam",(s*.071,2.914,1.453),(s*.045,2.92,2.248),.006,"Trim")
        # Tie both landing gear legs into a faired sill.
        rod("Sill",(.343*s,-.79,.791),(.362*s,.41,.789),.061,"Tomato")
        rod("Wheel fork",(.86*s,.07,.253),(.69*s,.07,.253),.032,"Chrome")
    case("Visor",(0,-.86,1.476),(.859,.29,.131),"Trim",.06)
    rod("Lower windshield seal",(-.46,-1.27,1.502),(.46,-1.27,1.502),.021,"Ivory")
    oval("Beacon",(0,2.89,2.307),(.038,.058,.035),"Ruby")


def save():
    dest = root/"rigged/gallery"
    dest.mkdir(parents=True,exist_ok=True)
    scene.tool_settings.transform_pivot_point = "MEDIAN_POINT"
    bpy.context.preferences.filepaths.save_version = 0
    # Offset the workbench only. Each GLB is centred on its own plinth.
    for group, dx in zip(scene.collection.children, (3,-3)):
        for obj in group.objects:
            obj.location.x += dx
    bpy.ops.object.select_all(action='DESELECT')
    bpy.ops.wm.save_as_mainfile(filepath=str(dest/"Passage.blend"),compress=True)
    for group, dx, name in zip(scene.collection.children, (3,-3), ("Tourer","Skylark")):
        bpy.ops.object.select_all(action='DESELECT')
        for obj in group.objects:
            obj.location.x -= dx
            obj.select_set(True)
        bpy.context.view_layer.objects.active = group.objects[0]
        bpy.ops.object.convert(target="MESH")
        bpy.ops.object.join()
        obj = bpy.context.object
        obj.name = name
        bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
        bpy.ops.export_scene.gltf(filepath=str(root/"Godot/gallery"/(name+".glb")),
                                   use_selection=True, export_animations=False, export_yup=True)


tourer()
car_trim()
plane()
plane_trim()
save()
