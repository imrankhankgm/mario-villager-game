import bpy, os, math
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
os.makedirs(OUT, exist_ok=True)

def clear():
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete()

def make_mat(name, color, metallic=0.0, roughness=0.6, emission=None, estr=1.2):
    m = bpy.data.materials.new(name); m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1)
        bsdf.inputs["Emission Strength"].default_value = estr
    return m

GREEN  = make_mat("DragonGreen", (0.10, 0.48, 0.18), roughness=0.55)
BELLY  = make_mat("BellyCream",  (0.96, 0.88, 0.62), roughness=0.8)
WINGM  = make_mat("WingMembrane",(0.85, 0.30, 0.06), roughness=0.7, emission=(0.5, 0.12, 0.0), estr=0.35)
HORN   = make_mat("HornBone",    (0.98, 0.80, 0.30), roughness=0.35)
DARK   = make_mat("Dark",        (0.05, 0.05, 0.06), roughness=0.4)
WHITE  = make_mat("EyeWhite",    (1.0, 1.0, 1.0), roughness=0.25)
REDM   = make_mat("MouthRed",    (0.75, 0.08, 0.08), roughness=0.6, emission=(0.6, 0.05, 0.0), estr=0.5)
EYEM   = make_mat("EyeGlow",     (1.0, 0.75, 0.05), roughness=0.3, emission=(1.0, 0.6, 0.0))

def _apply(obj):
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True); bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

def part(kind, name, material, location=(0,0,0), scale=(1,1,1), rotation=(0,0,0), **kw):
    if kind == "sphere":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=kw.get("seg",16), ring_count=kw.get("ring",12), radius=kw.get("radius",0.5), location=location)
    elif kind == "ico":
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=kw.get("sub",2), radius=kw.get("radius",0.5), location=location)
    elif kind == "cube":
        bpy.ops.mesh.primitive_cube_add(size=kw.get("size",1.0), location=location)
    elif kind == "cone":
        bpy.ops.mesh.primitive_cone_add(vertices=kw.get("verts",12), radius1=kw.get("r1",0.3), radius2=kw.get("r2",0.0), depth=kw.get("depth",0.8), location=location)
    elif kind == "cyl":
        bpy.ops.mesh.primitive_cylinder_add(vertices=kw.get("verts",12), radius=kw.get("radius",0.2), depth=kw.get("depth",0.8), location=location)
    o = bpy.context.active_object; o.name = name
    o.scale = scale; o.rotation_euler = rotation
    _apply(o)
    o.data.materials.append(material)
    return o

def group(name, parts, pivot):
    bpy.ops.object.select_all(action='DESELECT')
    for p in parts: p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    if len(parts) > 1: bpy.ops.object.join()
    o = bpy.context.active_object; o.name = name
    bpy.context.scene.cursor.location = pivot
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    return o

clear()
# Dragon faces Blender +Y -> glTF/Godot -Z, so Godot look_at() heads it correctly.

# ---- BODY (static group: torso, belly, neck base, legs, back spikes) ----
body_parts = []
body_parts.append(part("sphere","Torso",GREEN, location=(0,0,1.05), scale=(1.05,2.3,0.95), radius=0.5))
body_parts.append(part("sphere","Belly",BELLY, location=(0,0.18,0.82), scale=(0.82,1.9,0.68), radius=0.5))
# neck rising to head pivot (0,1.35,1.35)
body_parts.append(part("cyl","Neck",GREEN, location=(0,1.08,1.18), scale=(1,1,1), rotation=(math.radians(55),0,0), radius=0.30, depth=0.85))
# legs (front pair near neck, back pair near tail), short cylinders + feet
for sx in (-1,1):
    for fy in (0.72,-0.78):
        body_parts.append(part("cyl","Leg",GREEN, location=(sx*0.42,fy,0.62), rotation=(math.radians(18*sx*0),0,math.radians(sx*12)), radius=0.13, depth=0.55))
        body_parts.append(part("sphere","Foot",GREEN, location=(sx*0.48,fy+0.10,0.38), scale=(1.1,1.5,0.6), radius=0.16))
        for t in (-0.09,0,0.09):
            body_parts.append(part("cone","Claw",HORN, location=(sx*0.48+t,fy+0.30,0.34), rotation=(math.radians(90),0,0), r1=0.035, depth=0.16))
# back spikes along spine
for i,(yy,zz,ss) in enumerate([(0.95,1.52,0.34),(0.55,1.58,0.42),(0.12,1.60,0.48),(-0.32,1.58,0.42),(-0.72,1.52,0.34)]):
    body_parts.append(part("cone",f"Spike{i}",HORN, location=(0,yy,zz), scale=(0.55,1,1), rotation=(math.radians(-14),0,0), r1=0.13, depth=ss))
group("Body", body_parts, (0,0,0))

# ---- HEAD (pivot at neck joint) ----
HX,HY,HZ = 0,1.35,1.35
head_parts = []
head_parts.append(part("sphere","Skull",GREEN, location=(HX,HY+0.18,HZ-0.02), scale=(0.84,1.0,0.74), radius=0.5))
head_parts.append(part("sphere","Snout",GREEN, location=(HX,HY+0.62,HZ-0.10), scale=(0.62,0.95,0.48), radius=0.5))
head_parts.append(part("sphere","NoseBridge",GREEN, location=(HX,HY+0.42,HZ+0.18), scale=(0.55,0.8,0.4), radius=0.5))
for sx in (-1,1):
    # nostrils
    head_parts.append(part("sphere","Nostril",DARK, location=(sx*0.13,HY+1.02,HZ-0.02), scale=(1,0.7,0.7), radius=0.055))
    # eyes: white + glowing pupil
    head_parts.append(part("sphere","Eye",WHITE, location=(sx*0.30,HY+0.38,HZ+0.22), scale=(1,1,1), radius=0.13))
    head_parts.append(part("sphere","Pupil",EYEM, location=(sx*0.38,HY+0.46,HZ+0.24), scale=(1,1,1), radius=0.065))
    # brow horns sweeping back
    head_parts.append(part("cone","Horn",HORN, location=(sx*0.28,HY-0.18,HZ+0.42), rotation=(math.radians(115),0,math.radians(sx*-18)), r1=0.09, depth=0.55))
    # ear fins
    head_parts.append(part("cone","EarFin",WINGM, location=(sx*0.42,HY-0.05,HZ+0.18), scale=(0.35,1,1), rotation=(0,0,math.radians(sx*-100)), r1=0.16, depth=0.42))
    # upper fangs
    head_parts.append(part("cone","Fang",WHITE, location=(sx*0.20,HY+0.88,HZ-0.28), rotation=(math.radians(180),0,0), r1=0.045, depth=0.20))
# mouth interior (visible when jaw opens)
head_parts.append(part("sphere","MouthCavity",REDM, location=(HX,HY+0.55,HZ-0.24), scale=(0.5,0.85,0.28), radius=0.5))
# forehead spikes
head_parts.append(part("cone","CrestSpike",HORN, location=(HX,HY+0.25,HZ+0.42), rotation=(math.radians(-25),0,0), r1=0.07, depth=0.30))
group("Head", head_parts, (HX,HY-0.15,HZ-0.12))

# ---- JAW (pivot at jaw hinge) ----
JX,JY,JZ = HX, HY+0.05, HZ-0.30
jaw_parts = []
jaw_parts.append(part("sphere","LowerJaw",GREEN, location=(JX,JY+0.45,JZ+0.02), scale=(0.55,1.05,0.38), radius=0.5))
jaw_parts.append(part("sphere","Tongue",REDM, location=(JX,JY+0.42,JZ+0.14), scale=(0.38,0.85,0.18), radius=0.5))
for sx in (-1,1):
    jaw_parts.append(part("cone","Tooth",WHITE, location=(sx*0.17,JY+0.78,JZ+0.20), r1=0.04, depth=0.16))
group("Jaw", jaw_parts, (JX,JY,JZ))

# ---- WINGS (pivots at shoulders, flap on rotation.z in Godot) ----
def wing(side, name):
    # Flat membrane panels (thin cubes, yaw-only rotations) fanning
    # out and back from the shoulder, plus a leading-edge arm bone.
    sx = side
    px,py,pz = sx*0.42, 0.55, 1.42
    parts = []
    panels = [
        # (center dx, dy, dz, yaw_deg, length, width)
        (1.00, -0.18, 0.10, -12, 2.00, 0.78),   # front panel along leading edge
        (1.02, -0.78, 0.02, -38, 1.80, 0.68),   # middle panel
        (0.72, -1.28, -0.04, -62, 1.30, 0.55),  # rear panel
    ]
    for i,(dx,dy,dz,yaw,length,width) in enumerate(panels):
        parts.append(part("cube",f"Membrane{i}",WINGM, location=(px+sx*dx, py+dy, pz+dz), scale=(length,width,0.07), rotation=(0,0,math.radians(sx*yaw))))
    # arm bone along the leading edge
    parts.append(part("cube","WingArm",GREEN, location=(px+sx*0.95, py+0.28, pz+0.16), scale=(2.05,0.16,0.14), rotation=(0,0,math.radians(sx*-14))))
    parts.append(part("cone","WingClaw",HORN, location=(px+sx*1.92, py+0.48, pz+0.30), rotation=(0,0,math.radians(sx*-30)), r1=0.06, depth=0.30))
    return group(name, parts, (px,py,pz))

wing(1, "WingR")
wing(-1, "WingL")

# ---- TAIL (pivot at rear of body, sways on rotation.y in Godot) ----
TX,TY,TZ = 0,-1.05,1.05
tail_parts = []
tail_parts.append(part("sphere","TailBase",GREEN, location=(TX,TY-0.35,TZ), scale=(0.72,1.0,0.68), radius=0.5))
tail_parts.append(part("sphere","TailMid",GREEN, location=(TX,TY-0.95,TZ+0.10), scale=(0.52,0.9,0.5), radius=0.5))
tail_parts.append(part("cone","TailTip",GREEN, location=(TX,TY-1.55,TZ+0.22), rotation=(math.radians(78),0,0), r1=0.16, depth=0.85))
# spade tip
tail_parts.append(part("cone","Spade",HORN, location=(TX,TY-1.95,TZ+0.32), scale=(1.3,0.3,1.0), rotation=(math.radians(100),0,0), r1=0.26, depth=0.5))
for i,(yy,zz) in enumerate([(-0.35,1.38),(-0.85,1.42),(-1.3,1.45)]):
    tail_parts.append(part("cone",f"TailSpike{i}",HORN, location=(TX,TY+yy,zz), rotation=(math.radians(-20),0,0), r1=0.09, depth=0.28))
group("Tail", tail_parts, (TX,TY,TZ))

# mouth marker empty (fireball spawn point in Godot)
bpy.ops.object.empty_add(type='PLAIN_AXES', location=(HX, HY+1.05, HZ-0.18))
mouth = bpy.context.active_object; mouth.name = "Mouth"; mouth.empty_display_size = 0.12

bpy.ops.object.select_all(action='SELECT')
bpy.context.view_layer.objects.active = bpy.data.objects["Body"]
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,"dragon.glb"), export_format='GLB', use_selection=True, export_yup=True)
print("dragon done:", [o.name for o in bpy.context.scene.objects])
