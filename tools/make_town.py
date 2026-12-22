import bpy, os, math, random
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
os.makedirs(OUT, exist_ok=True)
random.seed(7)

def clear():
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete()

def make_mat(name, color, roughness=0.7, emission=None, estr=1.0):
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*color, 1)
    b.inputs["Roughness"].default_value = roughness
    if emission:
        b.inputs["Emission Color"].default_value = (*emission, 1)
        b.inputs["Emission Strength"].default_value = estr
    return m

def _apply(obj):
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True); bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)

def part(kind, name, material, location=(0,0,0), scale=(1,1,1), rotation=(0,0,0), **kw):
    if kind == "sphere":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=12, radius=kw.get("radius",0.5), location=location)
    elif kind == "cube":
        bpy.ops.mesh.primitive_cube_add(size=kw.get("size",1.0), location=location)
    elif kind == "cone":
        bpy.ops.mesh.primitive_cone_add(vertices=kw.get("verts",12), radius1=kw.get("r1",0.3), radius2=kw.get("r2",0.0), depth=kw.get("depth",0.8), location=location)
    elif kind == "cyl":
        bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=kw.get("radius",0.2), depth=kw.get("depth",0.8), location=location)
    o = bpy.context.active_object; o.name = name
    o.scale = scale; o.rotation_euler = rotation
    _apply(o)
    o.data.materials.append(material)
    return o

def finish(name, parts, fname, pivot=(0,0,0)):
    bpy.ops.object.select_all(action='DESELECT')
    for p in parts: p.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    if len(parts) > 1: bpy.ops.object.join()
    o = bpy.context.active_object; o.name = name
    bpy.context.scene.cursor.location = pivot
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,fname), export_format='GLB', use_selection=True, export_yup=True)
    print("town done:", fname)

# Front of every building faces Blender +Y -> Godot -Z (look_at centre works).

def house(fname, wall_c, roof_c, floors=1, w=2.8, d=2.4):
    clear()
    wall = make_mat(fname+"_wall", wall_c, roughness=0.9)
    roof = make_mat(fname+"_roof", roof_c, roughness=0.8)
    win  = make_mat(fname+"_win", (1.0,0.85,0.45), roughness=0.3, emission=(1.0,0.75,0.3), estr=1.6)
    door = make_mat(fname+"_door", (0.30,0.16,0.07), roughness=0.8)
    h = 1.7*floors
    parts = [part("cube","Walls",wall, location=(0,0,h/2), scale=(w,d,h))]
    # pyramid hip roof (4-sided cone, squashed to footprint)
    parts.append(part("cone","Roof",roof, location=(0,0,h+0.72), scale=(w*0.60,d*0.60,1.35), rotation=(0,0,math.radians(45)), verts=4, r1=1.45, depth=1.1))
    parts.append(part("cube","Chimney",wall, location=(w*0.25,-d*0.15,h+1.15), scale=(0.32,0.32,0.7)))
    parts.append(part("cube","Door",door, location=(0,d/2+0.03,0.62), scale=(0.62,0.06,1.24)))
    # windows: front row per floor, sides too
    for f in range(floors):
        z = 1.05 + f*1.7
        for x in (-w*0.32, w*0.32):
            if f == 0 and abs(x) < 0.5: continue
            parts.append(part("cube","WinF",win, location=(x,d/2+0.03,z), scale=(0.5,0.06,0.55)))
        for sx in (-1,1):
            parts.append(part("cube","WinS",win, location=(sx*(w/2+0.03),0,z), scale=(0.06,0.5,0.55)))
    finish("House", parts, fname)

house("house_a.glb", (0.92,0.82,0.62), (0.62,0.22,0.10), floors=1)
house("house_b.glb", (0.55,0.68,0.85), (0.16,0.20,0.42), floors=2, w=3.2, d=2.8)

# ---- tower / apartment block ----
clear()
twall = make_mat("TowerWall", (0.72,0.68,0.62), roughness=0.85)
troof = make_mat("TowerRoof", (0.30,0.28,0.30), roughness=0.9)
twin  = make_mat("TowerWin", (0.65,0.85,1.0), roughness=0.25, emission=(0.55,0.75,1.0), estr=0.9)
tdoor = make_mat("TowerDoor", (0.12,0.20,0.32), roughness=0.6)
parts = [part("cube","TowerBody",twall, location=(0,0,3.6), scale=(3.4,3.0,7.2)),
         part("cube","TowerRoofSlab",troof, location=(0,0,7.35), scale=(3.8,3.4,0.3)),
         part("cube","TowerDoor",tdoor, location=(0,1.53,0.85), scale=(0.8,0.06,1.7))]
for row in range(5):
    z = 1.9 + row*1.25
    for col in (-1.1,-0.37,0.37,1.1):
        if row == 0 and abs(col) < 0.5: continue
        parts.append(part("cube","WinF",twin, location=(col,1.53,z), scale=(0.5,0.06,0.65)))
    for sx in (-1,1):
        parts.append(part("cube","WinS",twin, location=(sx*1.73,0,z), scale=(0.06,0.5,0.65)))
finish("Tower", parts, "tower.glb")

# ---- villagers (joint pivots: ArmL/R, LegL/R, Head) ----
def person(fname, shirt_c, pants_c, skin_c, hair_c):
    clear()
    shirt = make_mat(fname+"_shirt", shirt_c, roughness=0.85)
    pants = make_mat(fname+"_pants", pants_c, roughness=0.85)
    skin  = make_mat(fname+"_skin", skin_c, roughness=0.7)
    hair  = make_mat(fname+"_hair", hair_c, roughness=0.9)
    dark  = make_mat(fname+"_dark", (0.08,0.06,0.05), roughness=0.6)
    # legs (pivot at hip)
    for sx, nm in ((-1,"LegL"),(1,"LegR")):
        lp = [part("cyl","Leg",pants, location=(sx*0.11,0,0.46), radius=0.085, depth=0.80),
              part("cube","Shoe",dark, location=(sx*0.11,0.07,0.05), scale=(0.16,0.28,0.09))]
        finish_leg = lp
        bpy.ops.object.select_all(action='DESELECT')
        for p in lp: p.select_set(True)
        bpy.context.view_layer.objects.active = lp[0]; bpy.ops.object.join()
        o = bpy.context.active_object; o.name = nm
        bpy.context.scene.cursor.location = (sx*0.11,0,0.88)
        bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
        # stash into a holding list via scene objects (joined later by name lookup)
    # arms (pivot at shoulder)
    for sx, nm in ((-1,"ArmL"),(1,"ArmR")):
        ap = [part("sphere","Sleeve",shirt, location=(sx*0.30,0,1.40), scale=(1,1,1), radius=0.11),
              part("cyl","Arm",skin, location=(sx*0.31,0,1.14), radius=0.065, depth=0.55)]
        bpy.ops.object.select_all(action='DESELECT')
        for p in ap: p.select_set(True)
        bpy.context.view_layer.objects.active = ap[0]; bpy.ops.object.join()
        o = bpy.context.active_object; o.name = nm
        bpy.context.scene.cursor.location = (sx*0.30,0,1.44)
        bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    # torso (static)
    torso = part("sphere","Torso",shirt, location=(0,0,1.18), scale=(0.66,0.46,0.95), radius=0.5)
    hips  = part("cube","Hips",pants, location=(0,0,0.90), scale=(0.40,0.30,0.28))
    # head (pivot at neck)
    hp = [part("sphere","HeadMesh",skin, location=(0,0,1.72), scale=(0.85,0.9,1.0), radius=0.22),
          part("sphere","Hair",hair, location=(0,-0.045,1.82), scale=(0.92,0.95,0.72), radius=0.23)]
    for sx in (-1,1):
        hp.append(part("sphere","Eye",dark, location=(sx*0.085,0.185,1.74), radius=0.028))
    bpy.ops.object.select_all(action='DESELECT')
    for p in hp: p.select_set(True)
    bpy.context.view_layer.objects.active = hp[0]; bpy.ops.object.join()
    o = bpy.context.active_object; o.name = "Head"
    bpy.context.scene.cursor.location = (0,0,1.52)
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,fname), export_format='GLB', use_selection=True, export_yup=True)
    print("town done:", fname)

person("person_a.glb", (0.85,0.25,0.20), (0.20,0.25,0.45), (0.92,0.68,0.50), (0.25,0.15,0.08))
person("person_b.glb", (0.20,0.55,0.80), (0.35,0.28,0.20), (0.62,0.42,0.28), (0.08,0.06,0.05))
person("person_c.glb", (0.30,0.70,0.35), (0.55,0.45,0.25), (0.95,0.75,0.58), (0.85,0.60,0.25))
print("ALL TOWN ASSETS DONE")
