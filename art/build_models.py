"""Little World original art library. Run Blender headless, never inside the APK.
Coordinates are authored in game-space (+Y up, +Z toward camera) and exported as glTF.
Lofted profiles and tailored proportions, not downloaded or AI-generated meshes.
"""
import bpy, math, json, os, tempfile
from pathlib import Path
from mathutils import Vector
from math import sin, cos, pi
OUT=Path(os.getcwd())/'art_assets'
OUT.mkdir(exist_ok=True)
PALETTE={'cream':'F4E3D0','white':'FFF5E7','ink':'493B35','rose':'D99B94','pink':'E4B2AA','wood':'B58D69','leaf':'91B38B','leaf2':'B4C99B','blue':'8CB9C3','yellow':'EAC57E','orange':'DC9C61','red':'CD776D','sand':'D8BC99','green':'A6BC83','brown':'98765E','purple':'B6A1C9'}
materials={}
def color(hex):
    h=PALETTE.get(hex,hex)
    v=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple(x/12.92 if x<=.04045 else ((x+.055)/1.055)**2.4 for x in v)+(1,)
def mat(key):
    if key not in materials:
        m=bpy.data.materials.new('Clay_'+key)
        m.use_nodes=True
        p=m.node_tree.nodes.get('Principled BSDF')
        p.inputs['Base Color'].default_value=color(key)
        p.inputs['Roughness'].default_value=.82
        p.inputs['Specular IOR Level'].default_value=.23
        m.diffuse_color=color(key)
        if key in ('wood','sand','brown'):
            # Tiny, deterministic, baked grain maps. No runtime noise shader.
            image=bpy.data.images.new('Grain_'+key,width=64,height=64,alpha=False)
            base=color(key)
            pixels=[]
            for y in range(64):
                for x in range(64):
                    grain=1.0+.045*sin(2*pi*(x/16+.12*sin(y/13)))+.018*sin(2*pi*x/5)
                    pixels.extend([max(0,min(1,base[i]*grain)) for i in range(3)]+[1.0])
            image.pixels[:]=pixels
            image.filepath_raw=str(Path(tempfile.gettempdir())/('littleworld_grain_'+key+'.png'))
            image.file_format='PNG'; image.save(); image.pack()
            t=m.node_tree.nodes.new('ShaderNodeTexImage');t.image=image
            m.node_tree.links.new(t.outputs['Color'],p.inputs['Base Color'])
        materials[key]=m
    return materials[key]
def coord(p): return (p[0],-p[2],p[1])
def empty(name,p=(0,0,0),parent=None):
    o=bpy.data.objects.new(name,None); bpy.context.collection.objects.link(o)
    o.parent=parent; o.location=coord(p); return o
def mesh(name,verts,faces,col,parent,p=(0,0,0)):
    # The game-to-Blender basis is a proper rotation, so winding is preserved.
    d=bpy.data.meshes.new(name+'_mesh'); d.from_pydata([coord(v) for v in verts],[],faces); d.update()
    o=bpy.data.objects.new(name,d); bpy.context.collection.objects.link(o); o.parent=parent; o.location=coord(p)
    d.materials.append(mat(col))
    for poly in d.polygons: poly.use_smooth=True
    # Stable cylindrical UVs for future authored/baked texture maps.
    uv=d.uv_layers.new(name='UVMap')
    for poly in d.polygons:
        for i in poly.loop_indices:
            x,y,z=verts[d.loops[i].vertex_index]
            uv.data[i].uv=((math.atan2(z,x)/(2*pi)+1)%1, .5+math.atan(y)*.30)
    return o
def loft(name,profile,col,parent,p=(0,0,0),segments=24):
    """Ring profile tuples (y, rx, rz, cx, cz). Profile is artist-authored."""
    vs=[]; fs=[]
    for y,rx,rz,cx,cz in profile:
        for i in range(segments):
            a=2*pi*i/segments
            vs.append((cx+rx*cos(a),y,cz+rz*sin(a)))
    for j in range(len(profile)-1):
        for i in range(segments):
            a=j*segments+i; b=j*segments+(i+1)%segments
            fs.append((a,a+segments,b+segments,b))
    fs.append(tuple(range(segments)))
    fs.append(tuple(reversed(range((len(profile)-1)*segments,len(profile)*segments))))
    return mesh(name,vs,fs,col,parent,p)
def soft(name,p,scale,col,parent,shape=1.0,lean=0.0,segments=24):
    sx,sy,sz=scale
    profile=[]
    for j in range(15):
        t=-pi/2+pi*j/14
        r=max(.003,cos(t))**shape
        y=sin(t)
        profile.append((y*sy/2,sx*r/2,sz*r/2,0,lean*y))
    return loft(name,profile,col,parent,p,segments)
def block(name,p,dim,col,parent,r=.12):
    # Beveled solid with authored dimensions, applied modifier and weighted normals.
    bpy.ops.mesh.primitive_cube_add(size=1)
    o=bpy.context.object; o.name=name; o.parent=parent
    o.location=coord(p); o.dimensions=(dim[0],dim[2],dim[1])
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    b=o.modifiers.new('SoftEdges','BEVEL'); b.width=min(r,min(dim)*.28); b.segments=3
    bpy.ops.object.modifier_apply(modifier=b.name)
    n=o.modifiers.new('WeightedNormals','WEIGHTED_NORMAL'); bpy.ops.object.modifier_apply(modifier=n.name)
    o.data.materials.append(mat(col))
    for poly in o.data.polygons: poly.use_smooth=True
    return o
def tilt(o,z=0,x=0):
    o.rotation_euler[1]=math.radians(-z);o.rotation_euler[0]=math.radians(x)
    return o
def reset():
    bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
def combine_static(name):
    # Join only meshes sharing the same parent pivot and material. Keep all
    # rigged parts, moving pivots and recolorable named surfaces independent.
    groups={}
    for o in list(bpy.context.scene.objects):
        if o.type!='MESH' or o.parent is None or any(m.type=='ARMATURE' for m in o.modifiers):
            continue
        if len(o.data.materials)!=1:continue
        family=''
        if name=='cottage':
            family=next((q for q in ('RoofSeam','Roof','Walls') if o.name.startswith(q)),'')
        elif name=='crayon':
            family=next((q for q in ('Body','Tip','Stripe') if o.name.startswith(q)),'')
        groups.setdefault((o.parent.name,o.data.materials[0].name,family),[]).append(o)
    for key,objects in groups.items():
        if len(objects)<2:continue
        bpy.ops.object.select_all(action='DESELECT')
        for o in objects:o.select_set(True)
        bpy.context.view_layer.objects.active=objects[0]
        bpy.ops.object.join()
        if key[2]:bpy.context.object.name=key[2]+'_Batch'

def export(name, animated=False):
    combine_static(name)
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',export_apply=True,export_animations=animated,export_cameras=False,export_lights=False,export_draco_mesh_compression_enable=False)
def animal(kind):
    reset();root=empty('Character');body=empty('Body',(0,.12,0),root)
    fur={'rabbit':'cream','dog':'sand','cat':'orange','cow':'white'}[kind]
    # Pear-shaped torso, broader cheeks and softer feet; profiles differ by species.
    loft('Torso',[(0.10,.12,.12,0,0),(.18,.48,.41,0,0),(.36,.67,.53,0,-.04),(.64,.66,.54,0,-.06),(.90,.53,.45,0,-.01),(1.05,.30,.29,0,.03),(1.10,.02,.02,0,.03)],fur,body)
    head=empty('Head',(0,1.35,.20),body)
    loft('Face',[(-.52,.04,.05,0,.03),(-.43,.37,.31,0,.06),(-.26,.58,.47,0,.07),(.02,.66,.52,0,.02),(.30,.58,.47,0,-.025),(.47,.37,.32,0,-.05),(.54,.03,.03,0,-.05)],fur,head)
    muzzle='pink' if kind=='cow' else 'cream'
    soft('Muzzle',(0,-.20,.46),(.65 if kind=='cow' else .50,.32,.37),muzzle,head,.84)
    for i,x in enumerate((-.29,.29)):
        side='L' if i==0 else 'R'
        eye=empty('Eye'+side,(x,.08,.51),head)
        soft('Pupil'+side,(0,0,0),(.19,.235,.125),'ink',eye,.9)
        soft('Glint'+side,(-.04,.060,.060),(.055,.055,.025),'white',eye)
        soft('Cheek'+side,(x*1.35,-.11,.44),(.25,.13,.075),'pink',head)
        soft('Foot'+side,(x,.16,.46),(.48,.28,.59),fur,body,.72)
        soft('Arm'+side,(x*1.9,.54,.24),(.29,.50,.37),fur,body,.92)
        ear=empty('Ear'+side,(x*1.1,.46,-.04),head)
        if kind=='rabbit':
            tilt(ear,z=-x*42)
            loft('EarOuter'+side,[(0,.08,.07,0,0),(.12,.14,.12,0,0),(.38,.17,.13,0,0),(.72,.15,.11,0,-.025),(.94,.07,.07,0,-.05),(1.0,.008,.008,0,-.05)],fur,ear,segments=20)
            soft('EarInner'+side,(0,.49,.108),(.17,.70,.065),'pink',ear,.7)
        elif kind=='dog':
            ear.location=coord((x*1.95,.25,-.06));tilt(ear,z=x*32)
            loft('Floppy'+side,[(-.66,.025,.02,0,0),(-.53,.18,.13,0,.02),(-.22,.20,.14,0,.025),(0,.14,.12,0,0),(.12,.01,.01,0,0)],'brown',ear,segments=20)
        elif kind=='cat':
            tilt(ear,z=-x*35)
            loft('Triangle'+side,[(0,.25,.18,0,0),(.13,.21,.15,0,0),(.38,.11,.08,0,0),(.53,.012,.014,0,0)],fur,ear,segments=20)
            soft('EarInner'+side,(0,.19,.133),(.21,.32,.045),'pink',ear,.7)
            for k in range(2):
                tilt(soft('Whisker'+side+str(k),(x*1.75,-.16-k*.075,.56),(.30,.025,.022),'brown',head),z=x*(22+k*19))
        else:
            ear.location=coord((x*1.9,.27,-.04));tilt(ear,z=x*37)
            soft('CowEar'+side,(0,0,0),(.54,.25,.31),fur,ear,.85)
            soft('CowInner'+side,(0,0,.13),(.31,.14,.06),'pink',ear)
            horn=empty('Horn'+side,(x*.95,.52,-.03),head);tilt(horn,z=-x*48)
            loft('HornTip'+side,[(0,.14,.12,0,0),(.15,.10,.09,0,0),(.29,.04,.04,0,0),(.34,.008,.008,0,0)],'sand',horn,segments=16)
            soft('Nostril'+side,(x*.55,-.20,.65),(.08,.07,.05),'brown',head)
            soft('Spot'+side,(x*1.9,.64,.04),(.24,.56,.58),'brown',body,.9)
    if kind!='cow':
        soft('Nose',(0,-.09,.65),(.16,.11,.09),'brown',head,.7)
        soft('Mouth',(0,-.29,.625),(.13,.035,.025),'brown',head)
    tail=empty('Tail',(0,.64,-.52),body)
    if kind in ('dog','cat'):
        loft('TailForm',[(0,.13,.12,0,0),(.24,.14,.12,.02,-.08),(.52,.105,.09,.08,-.13),(.78,.06,.06,.14,-.10),(.88,.012,.012,.17,-.07)],fur,tail,segments=16)
        tilt(tail,x=-30)
    else:soft('TailForm',(0,0,-.04),(.44,.45,.44),fur,tail,.75)
    # A genuine two-bone skin on the tailored torso; head/eyes/ears keep their named pivots.
    skin=next(o for o in body.children if o.name.startswith('Torso') and o.type=='MESH')
    arm_data=bpy.data.armatures.new('BreathSkeleton')
    arm=bpy.data.objects.new('BreathRig',arm_data)
    bpy.context.collection.objects.link(arm);arm.parent=body
    bpy.ops.object.select_all(action='DESELECT')
    arm.select_set(True);bpy.context.view_layer.objects.active=arm
    bpy.ops.object.mode_set(mode='EDIT')
    low=arm_data.edit_bones.new('LowerBody');low.head=(0,0,.10);low.tail=(0,0,.55)
    upper=arm_data.edit_bones.new('Chest');upper.head=(0,0,.55);upper.tail=(0,0,1.10);upper.parent=low;upper.use_connect=True
    # Four separate limb bones parented to the torso; their weighted meshes
    # stay in the existing Body pivot so interaction transforms remain valid.
    for side,x in [('L',-.29),('R',.29)]:
        b=arm_data.edit_bones.new('ArmJoint'+side)
        b.head=coord((x*1.9,.76,.24));b.tail=coord((x*1.9,.34,.24));b.parent=upper
        b=arm_data.edit_bones.new('FootJoint'+side)
        b.head=coord((x,.25,.35));b.tail=coord((x,.15,.65));b.parent=low
    bpy.ops.object.mode_set(mode='OBJECT')
    for part in ('ArmL','ArmR','FootL','FootR'):
        limb=next(o for o in body.children if o.type=='MESH' and o.name.startswith(part))
        bone=part[:-1]+'Joint'+part[-1]
        g=limb.vertex_groups.new(name=bone);g.add([v.index for v in limb.data.vertices],1.0,'REPLACE')
        mod=limb.modifiers.new('LimbSkin','ARMATURE');mod.object=arm
    lower_group=skin.vertex_groups.new(name='LowerBody');upper_group=skin.vertex_groups.new(name='Chest')
    for v in skin.data.vertices:
        weight=max(0.0,min(1.0,(v.co.z-.32)/.43))
        lower_group.add([v.index],1-weight,'REPLACE')
        upper_group.add([v.index],weight,'REPLACE')
    deform=skin.modifiers.new('Skin','ARMATURE');deform.object=arm
    chest=arm.pose.bones['Chest']
    for frame,scale in [(1,1.0),(25,1.055),(49,1.0)]:
        chest.scale=(scale,1.0,scale)
        chest.keyframe_insert(data_path='scale',frame=frame,group='Chest')
    for side,sign in [('L',-1),('R',1)]:
        for part in ('Arm','Foot'):
            bone=arm.pose.bones[part+'Joint'+side]
            bone.rotation_mode='XYZ'
            amount=.075 if part=='Arm' else .045
            for frame,phase in [(1,0),(13,1),(25,0),(37,-1),(49,0)]:
                bone.rotation_euler=(sign*amount*phase,0,sign*amount*.45*phase)
                bone.keyframe_insert(data_path='rotation_euler',frame=frame,group=bone.name)
    arm.animation_data.action.name='GentleIdle'
    bpy.context.scene.render.fps=24;bpy.context.scene.frame_end=49;bpy.context.scene.frame_set(1)
    export(kind,animated=True)
def house():
    reset();r=empty('Cottage')
    block('Walls',(0,.78,0),(2.35,1.56,1.85),'cream',r,.14)
    # Continuous sculpted roof with thick rolled eaves.
    for sign in (-1,1):
        tilt(block('Roof'+str(sign),(sign*.58,1.77,0),(1.51,.22,2.18),'rose',r,.11),z=-sign*29)
        for z in (-.7,0,.7):
            tilt(block('RoofSeam'+str(sign)+str(z),(sign*.60,1.88,z),(1.45,.055,.05),'pink',r,.02),z=-sign*29)
    block('Chimney',(.65,1.95,-.32),(.32,.68,.40),'wood',r,.065)
    block('Door',(0,.48,.96),(.53,.90,.10),'wood',r,.15)
    soft('Handle',(.15,.45,1.04),(.09,.09,.07),'yellow',r)
    for x in (-.76,.76):
        block('WindowFrame'+str(x),(x,1.02,.97),(.53,.55,.09),'white',r,.09)
        block('Window'+str(x),(x,1.02,1.025),(.40,.42,.045),'blue',r,.07)
        block('Mullion'+str(x),(x,1.02,1.06),(.045,.43,.045),'white',r,.01)
        block('WindowBox'+str(x),(x,.73,1.06),(.56,.14,.25),'wood',r,.05)
        for k in range(3):soft('Flower'+str(x)+str(k),(x-.16+.16*k,.85,1.12),(.16,.16,.15),['pink','yellow','leaf'][k],r)
    export('cottage')
def tree():
    reset();r=empty('Tree')
    loft('Trunk',[(0,.20,.19,0,0),(.18,.18,.16,0,0),(.57,.13,.12,.02,0),(1.12,.10,.10,.04,0),(1.45,.06,.06,.07,0)],'wood',r,segments=16)
    crown=empty('Crown',(0,1.58,0),r)
    for j,(p,sz,c) in enumerate([((0,0,0),(1.64,1.62,1.47),'leaf'),((-.47,.04,.14),(1.06,1.16,1.03),'leaf2'),((.44,-.06,.08),(1.10,1.12,1.07),'leaf'),((.06,.45,-.03),(1.10,1.11,1.08),'leaf2')]):
        soft('Canopy'+str(j),p,sz,c,crown,.79)
    export('tree')
def fruit(kind):
    reset();r=empty('Fruit')
    c={'apple':'red','pear':'yellow','orange':'orange'}[kind]
    if kind=='pear':
        profile=[(-.25,.04,.04,0,0),(-.21,.17,.16,0,0),(-.10,.245,.23,0,0),(.04,.22,.21,0,0),(.17,.13,.13,0,0),(.25,.07,.07,0,0),(.27,.025,.025,0,0)]
    else:
        profile=[(-.24,.045,.045,0,0),(-.21,.15,.15,0,0),(-.12,.23,.23,0,0),(.04,.25,.25,0,0),(.17,.21,.21,0,0),(.23,.11,.11,0,0),(.225,.03,.03,0,0)]
    loft('FruitSkin',profile,c,r,segments=24)
    if kind!='orange':tilt(soft('Stem',(0,.29,0),(.065,.17,.065),'wood',r),z=-14)
    tilt(soft('Leaf',(.095,.28,.025),(.23,.072,.10),'leaf',r,.85),z=18)
    export(kind)
def prop(kind):
    reset();r=empty('Prop')
    if kind=='plant':
        loft('Pot',[(0,.30,.30,0,0),(.08,.32,.32,0,0),(.44,.43,.43,0,0),(.51,.43,.43,0,0)],'rose',r,segments=24)
        loft('Soil',[(.50,.38,.38,0,0),(.52,.38,.38,0,0)],'brown',r,segments=24)
        for i in range(5):
            a=(i-2)*.34
            tilt(soft('Leaf'+str(i),(a,.92+(.2 if i==2 else 0),.02),(.37,.84,.17),'leaf' if i%2 else 'leaf2',r,.75),z=-a*80)
    elif kind=='crayon':
        loft('Body',[(-.72,.23,.23,0,0),(-.66,.31,.31,0,0),(.59,.31,.31,0,0),(.66,.27,.27,0,0)],'blue',r)
        loft('Tip',[(.65,.27,.27,0,0),(.98,.04,.04,0,0),(1.02,.008,.008,0,0)],'blue',r)
        loft('Paper',[(-.53,.319,.319,0,0),(.36,.319,.319,0,0)],'cream',r)
        for y in (-.44,.27):loft('Stripe'+str(y),[(y,.322,.322,0,0),(y+.05,.322,.322,0,0)],'blue',r)
    elif kind=='toy':
        block('Base',(0,.22,0),(.78,.42,.64),'wood',r,.10)
        block('Cabin',(-.12,.53,0),(.43,.43,.57),'rose',r,.10)
        for x in (-.25,.25):
            for z in (-.36,.36):
                soft('Wheel'+str(x)+str(z),(x,.13,z),(.26,.26,.12),'brown',r,.70)
        block('Window',(-.12,.55,.30),(.27,.23,.05),'blue',r,.04)
    elif kind=='circle':
        loft('Piece',[(-.24,.65,.65,0,0),(-.20,.72,.72,0,0),(.20,.72,.72,0,0),(.24,.65,.65,0,0)],'rose',r)
    elif kind=='square':
        block('Piece',(0,0,0),(1.36,.48,1.36),'blue',r,.12)
    elif kind=='triangle':
        # Genuine triangle with rounded bevels, not a cone.
        vs=[(cos(pi/2+2*pi*i/3)*.87,y,sin(pi/2+2*pi*i/3)*.87) for y in (-.24,.24) for i in range(3)]
        o=mesh('Piece',vs,[(0,1,2),(5,4,3),(0,3,4,1),(1,4,5,2),(2,5,3,0)],'green',r)
        bpy.context.view_layer.objects.active=o;bpy.ops.object.select_all(action='DESELECT');o.select_set(True)
        b=o.modifiers.new('Rounded','BEVEL');b.width=.075;b.segments=3;bpy.ops.object.modifier_apply(modifier=b.name)
    elif kind=='puzzle':
        # Single continuous jigsaw silhouette from a rounded outline with one tab.
        outline=[(-.75,-.63),(.64,-.63),(.76,-.48),(.76,-.23),(.94,-.26),(1.08,-.14),(1.10,.08),(.94,.24),(.76,.22),(.76,.48),(.62,.63),(-.62,.63),(-.75,.48)]
        vs=[(x,y,z) for y in (-.20,.20) for x,z in outline];n=len(outline)
        fs=[tuple(range(n)),tuple(reversed(range(n,2*n)))]+[(i,i+n,(i+1)%n+n,(i+1)%n) for i in range(n)]
        o=mesh('Piece',vs,fs,'blue',r)
        bpy.context.view_layer.objects.active=o;bpy.ops.object.select_all(action='DESELECT');o.select_set(True)
        b=o.modifiers.new('Rounded','BEVEL');b.width=.075;b.segments=3;bpy.ops.object.modifier_apply(modifier=b.name)
    elif kind=='card':
        block('Frame',(0,0,0),(1.72,1.76,.25),'cream',r,.14)
        block('Back',(0,0,.15),(1.42,1.47,.08),'blue',r,.09)
        soft('Medallion',(0,0,.21),(.64,.64,.06),'white',r,.70)
        soft('Center',(0,0,.25),(.30,.30,.05),'yellow',r,.75)
    export(kind)

def decor_asset(kind):
    reset();r=empty('Decor')
    if kind=='sofa':
        block('Plinth',(0,.26,0),(3.12,.32,1.55),'wood',r,.14)
        block('Back',(0,1.03,-.58),(3.0,1.30,.40),'rose',r,.19)
        for x in (-.73,.73):
            block('Seat'+str(x),(x,.61,.05),(1.35,.36,1.24),'rose',r,.17)
            block('BackCushion'+str(x),(x,1.03,-.37),(1.33,.82,.31),'pink',r,.17)
        for x in (-1.39,1.39):block('Arm'+str(x),(x,.82,0),(.42,.77,1.52),'rose',r,.19)
        tilt(block('Pillow',(.84,.99,.04),(.56,.58,.27),'cream',r,.12),z=14)
    elif kind=='window':
        block('Outer',(0,1.22,0),(2.82,2.42,.22),'cream',r,.14)
        for x in (-.64,.64):
            for y in (.66,1.78):
                block('Glass'+str(x)+str(y),(x,y,.15),(1.17,1.01,.08),'blue',r,.07)
        block('Sill',(0,.08,.22),(3.02,.16,.53),'wood',r,.06)
        for x in (-1.53,1.53):
            for k in range(3):
                block('Curtain'+str(x)+str(k),(x+(k-1)*.13,1.24,.29),(.21,2.25,.16),'pink',r,.07)
        block('Rod',(0,2.53,.20),(3.56,.09,.09),'wood',r,.04)
    elif kind=='shelf':
        for x in (-.96,.96):block('Post'+str(x),(x,1.12,0),(.15,2.22,.64),'wood',r,.045)
        for y in (.19,1.10,2.18):block('Shelf'+str(y),(0,y,0),(2.03,.14,.76),'wood',r,.06)
        for i in range(5):block('Book'+str(i),(-.70+i*.27,1.52,.03),(.20,.68,.42),['blue','rose','cream','green','yellow'][i],r,.035)
        for i in range(3):block('Box'+str(i),(-.60+i*.60,.52,0),(.48,.48,.49),['rose','blue','green'][i],r,.09)
    elif kind=='bed':
        block('Base',(0,.28,0),(2.75,.42,1.75),'wood',r,.12)
        block('Headboard',(0,1.02,-.72),(2.75,1.38,.23),'rose',r,.16)
        block('Mattress',(0,.62,0),(2.60,.32,1.60),'cream',r,.14)
        for x in (-.63,.63):block('Pillow'+str(x),(x,.89,-.43),(1.08,.25,.55),'white',r,.11)
        block('Quilt',(0,.86,.29),(2.52,.25,.85),'blue',r,.11)
        for x in (-.80,0,.80):block('QuiltStitch'+str(x),(x,.994,.29),(.025,.012,.73),'cream',r,.005)
    elif kind=='bench':
        block('Seat',(0,.60,0),(2.4,.21,.80),'wood',r,.08)
        block('Back',(0,1.04,-.34),(2.4,.58,.15),'wood',r,.08)
        for x in (-.85,.85):block('Leg'+str(x),(x,.25,0),(.22,.50,.66),'brown',r,.06)
    elif kind=='flowerbed':
        loft('Mound',[(0,.9,.55,0,0),(.13,.91,.56,0,0),(.24,.77,.45,0,0)],'brown',r,segments=24)
        for i in range(5):
            x=(i-2)*.32;z=.12*cos(i*2.4)
            loft('Stem'+str(i),[(.21,.035,.035,x,z),(.52,.032,.032,x,z)],'leaf',r,segments=8)
            for j in range(5):
                a=2*pi*j/5;soft('Petal'+str(i)+str(j),(x+.115*cos(a),.54+.115*sin(a),z+.05),(.17,.17,.09),['pink','yellow','cream'][i%3],r,segments=12)
            soft('Center'+str(i),(x,.54,z+.1),(.13,.13,.07),'orange',r,segments=12)
    elif kind=='fence':
        for x in (-1.25,0,1.25):
            block('Picket'+str(x),(x,.49,0),(.17,.98,.18),'cream',r,.065)
            soft('Cap'+str(x),(x,1.0,0),(.20,.20,.20),'cream',r,segments=12)
        for y in (.36,.73):block('Rail'+str(y),(0,y,0),(2.75,.12,.12),'cream',r,.035)
    elif kind=='basket':
        # Hollow woven bowl, closed wall profile with interior and raised rim.
        loft('WovenWall',[(.12,.61,.52,0,0),(.25,.69,.59,0,0),(.50,.84,.70,0,0),(.72,.91,.77,0,0),(.73,.83,.69,0,0),(.48,.76,.62,0,0),(.25,.60,.51,0,0),(.18,.04,.04,0,0)],'wood',r,segments=32)
        for y,rad in ((.28,.72),(.45,.80),(.62,.89),(.73,.92)):
            loft('Weave'+str(y),[(y-.025,rad,rad*.85,0,0),(y,rad+.015,rad*.85+.015,0,0),(y+.025,rad,rad*.85,0,0)],'sand',r,segments=32)
    elif kind=='rug':
        block('RugBase',(0,.04,0),(4.5,.08,2.5),'blue',r,.035)
        block('Inset',(0,.085,0),(4.22,.025,2.22),'cream',r,.01)
        block('Inner',(0,.104,0),(4.02,.018,2.02),'blue',r,.008)
        for x in (-1.4,0,1.4):
            soft('Pattern'+str(x),(x,.12,0),(.50,.025,.50),'white',r,segments=16)
    elif kind=='cabinet':
        # Cabinet body with real open space; door separately imported on hinge.
        for x in (-.90,.90):block('Side'+str(x),(x,1.1,0),(.16,2.1,.78),'wood',r,.055)
        for y in (.12,.73,1.43,2.11):block('Shelf'+str(y),(0,y,0),(1.80,.12,.78),'wood',r,.055)
        block('Back',(0,1.1,-.35),(1.79,2.0,.10),'brown',r,.035)
        for i in range(3):block('Book'+str(i),(-.52+.48*i,1.01,.05),(.31,.42,.28),['rose','blue','yellow'][i],r,.045)
    elif kind=='cabinet_door':
        block('Door',(0.87,0,0),(1.74,1.84,.15),'green',r,.07)
        block('Inset',(.87,0,.09),(1.42,1.47,.045),'leaf2',r,.035)
        soft('Knob',(1.53,0,.15),(.18,.18,.13),'yellow',r,segments=16)
    export(kind)

for k in ('rabbit','dog','cat','cow'):animal(k)
house();tree()
for k in ('apple','pear','orange'):fruit(k)
for k in ('plant','crayon','toy','circle','square','triangle','puzzle','card'):prop(k)
for k in ('sofa','window','shelf','bed','bench','flowerbed','fence','basket','rug','cabinet','cabinet_door'):decor_asset(k)
# Human-readable asset manifest; Blender mesh data is independently inspected by tests.
(OUT/'manifest.json').write_text(json.dumps({'version':1,'style':'warm matte sculpted toy','models':sorted(x.stem for x in OUT.glob('*.glb'))},indent=2))
