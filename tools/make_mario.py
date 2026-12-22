"""Mario-style plumber (original low-poly model built from primitives).

Each limb is exported as its own mesh whose ORIGIN sits at the joint
(shoulder / hip / neck), so Godot can rotate ArmL/ArmR/LegL/LegR/Head
around the correct pivot for a walk cycle. Face/front is Blender -Y.
"""
import bpy, os
from mathutils import Vector

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
os.makedirs(OUT, exist_ok=True)

bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete()

def mat(name, rgb):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*rgb, 1)
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.65
    return m

RED   = mat("Red",    (0.85, 0.07, 0.07))
BLUE  = mat("Blue",   (0.07, 0.24, 0.85))
SKIN  = mat("Skin",   (0.99, 0.76, 0.56))
BROWN = mat("Brown",  (0.32, 0.16, 0.06))
WHITE = mat("White",  (0.96, 0.96, 0.96))
BLACK = mat("Black",  (0.05, 0.05, 0.08))
YELLO = mat("Yellow", (1.0, 0.8, 0.1))

def _finish(obj, material, scale=None, rot=None):
    if scale: obj.scale = scale
    if rot: obj.rotation_euler = rot
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    if material: obj.data.materials.append(material)
    return obj

def box(name, loc, size, material, rot=None):
    bpy.ops.mesh.primitive_cube_add(location=loc)
    o = bpy.context.active_object; o.name = name
    return _finish(o, material, scale=(size[0]/2, size[1]/2, size[2]/2), rot=rot)

def sphere(name, loc, radius, material, scale=(1,1,1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=12, radius=radius, location=loc)
    o = bpy.context.active_object; o.name = name
    return _finish(o, material, scale=scale)

def cyl(name, loc, radius, depth, material, rot=(0,0,0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=radius, depth=depth, location=loc)
    o = bpy.context.active_object; o.name = name
    return _finish(o, material, rot=rot)

def make_part(name, pivot, objs):
    """Join objs into one mesh with its origin at `pivot` (the joint)."""
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1: bpy.ops.object.join()
    part = bpy.context.active_object; part.name = name
    bpy.context.scene.cursor.location = pivot
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.context.scene.cursor.location = (0, 0, 0)
    return part

parts = []

# ---- Arms: red sleeve -> skin forearm -> white glove (pivot at shoulder)
for side, sx in (("L", -1), ("R", 1)):
    shoulder = (0.44 * sx, 0, 1.08)
    sleeve = cyl(f"Sleeve{side}", (0.50*sx, 0, 0.98), 0.13, 0.30, RED)
    fore   = cyl(f"Fore{side}",   (0.54*sx, 0, 0.76), 0.10, 0.26, SKIN)
    glove  = sphere(f"Glove{side}", (0.56*sx, 0, 0.58), 0.13, WHITE, scale=(1, 1, 0.9))
    parts.append(make_part(f"Arm{side}", shoulder, [sleeve, fore, glove]))

# ---- Legs: blue overall leg -> brown shoe pointing forward (-Y)
for side, sx in (("L", -1), ("R", 1)):
    hip = (0.18 * sx, 0, 0.62)
    leg  = cyl(f"Leg{side}", (0.18*sx, 0, 0.42), 0.14, 0.42, BLUE)
    shoe = box(f"Shoe{side}", (0.18*sx, -0.10, 0.12), (0.24, 0.42, 0.18), BROWN)
    toe  = sphere(f"Toe{side}", (0.18*sx, -0.30, 0.12), 0.12, BROWN, scale=(1, 1, 0.75))
    parts.append(make_part(f"Leg{side}", hip, [leg, shoe, toe]))

# ---- Torso: blue overalls + red shirt top + yellow buttons (pivot at waist)
torso_objs = [
    box("Overalls", (0, 0, 0.82), (0.62, 0.40, 0.55), BLUE),
    box("Shirt",    (0, 0, 1.06), (0.66, 0.42, 0.22), RED),
    sphere("ButtonL", (-0.16, -0.21, 1.05), 0.05, YELLO),
    sphere("ButtonR", ( 0.16, -0.21, 1.05), 0.05, YELLO),
]
parts.append(make_part("Torso", (0, 0, 0.62), torso_objs))

# ---- Head + cap + face (pivot at neck), front = -Y
head_objs = [
    sphere("Head", (0, 0, 1.38), 0.34, SKIN, scale=(1.05, 0.95, 1.0)),
    sphere("Nose", (0, -0.34, 1.34), 0.12, SKIN),
    sphere("EarL", (-0.35, 0, 1.36), 0.09, SKIN),
    sphere("EarR", ( 0.35, 0, 1.36), 0.09, SKIN),
    # mustache: flattened brown bar under the nose
    box("Mustache", (0, -0.30, 1.20), (0.38, 0.10, 0.09), BROWN),
    sphere("MustacheL", (-0.20, -0.29, 1.22), 0.07, BROWN, scale=(1.3, 0.7, 0.7)),
    sphere("MustacheR", ( 0.20, -0.29, 1.22), 0.07, BROWN, scale=(1.3, 0.7, 0.7)),
    # eyes
    sphere("EyeL", (-0.12, -0.30, 1.46), 0.055, BLACK, scale=(0.8, 0.5, 1.4)),
    sphere("EyeR", ( 0.12, -0.30, 1.46), 0.055, BLACK, scale=(0.8, 0.5, 1.4)),
    # side hair
    box("HairL", (-0.34, 0.05, 1.42), (0.10, 0.30, 0.28), BROWN),
    box("HairR", ( 0.34, 0.05, 1.42), (0.10, 0.30, 0.28), BROWN),
    # red cap: dome + front brim + white badge
    sphere("Cap", (0, 0.03, 1.54), 0.36, RED, scale=(1.05, 1.0, 0.62)),
    cyl("Brim", (0, -0.34, 1.56), 0.20, 0.05, RED),
    cyl("Badge", (0, -0.33, 1.62), 0.08, 0.04, WHITE, rot=(1.5708, 0, 0)),
]
# flatten the brim into an ellipse-ish visor
brim = head_objs[-2]; brim.scale = (1.15, 1.0, 1.0)
bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
parts.append(make_part("Head", (0, 0, 1.08), head_objs))

bpy.ops.object.select_all(action='DESELECT')
for p in parts: p.select_set(True)
bpy.context.view_layer.objects.active = parts[0]
bpy.ops.export_scene.gltf(
    filepath=os.path.join(OUT, "mario.glb"), export_format='GLB',
    use_selection=True, export_yup=True)
print("mario.glb exported:", [p.name for p in parts])
