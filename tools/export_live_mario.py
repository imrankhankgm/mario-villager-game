"""Export the live-built Mario (mario-live/mario.blend) for Godot.

Groups the separate primitive parts of that model into joint-pivoted
parts (ArmL/ArmR/LegL/LegR/Torso/Head) matching what player.gd drives,
then exports assets/mario.glb. Run:
  Blender --background ../mario-live/mario.blend --python tools/export_live_mario.py
"""
import bpy, os

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "mario.glb")
CHECK = "/Users/imrannkhan/Documents/Projects/mario-live/grouped_check.png"

GROUPS = [
    # name, pivot (shoulder/hip/waist/neck), member object names
    ("ArmL", (-0.30, 0, 1.12), ["SleeveL", "GloveL"]),
    ("ArmR", ( 0.30, 0, 1.12), ["SleeveR", "GloveR"]),
    ("LegL", (-0.14, 0, 0.74), ["LegL", "ShoeL"]),
    ("LegR", ( 0.14, 0, 0.74), ["LegR", "ShoeR"]),
    ("Torso", (0, 0, 0.65),
     ["Torso", "Overalls", "StrapL", "StrapR", "ButtonL", "ButtonR"]),
    ("Head", (0, 0, 1.20),
     ["Head", "Nose", "EarL", "EarR", "EyeWhiteL", "EyeWhiteR",
      "PupilL", "PupilR", "Mustache", "Hair",
      "CapDome", "CapBrim", "CapBadge"]),
]

def make_part(name, pivot, members):
    bpy.ops.object.select_all(action='DESELECT')
    objs = []
    for n in members:
        o = bpy.data.objects.get(n)
        if o is None:
            print("[export] MISSING", n)
        else:
            objs.append(o)
    # bake rotation/scale into meshes so Godot pivot nodes start identity
    for o in objs:
        bpy.ops.object.select_all(action='DESELECT')
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    part = bpy.context.active_object
    part.name = name
    bpy.context.scene.cursor.location = pivot
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    bpy.context.scene.cursor.location = (0, 0, 0)
    return part

parts = [make_part(n, p, m) for n, p, m in GROUPS]

# sanity/preview render (front ShotCam, Eevee) before exporting
cam_data = bpy.data.cameras.new("ShotCam")
cam = bpy.data.objects.new("ShotCam", cam_data)
cam.location = (0, -4.6, 1.15); cam.rotation_euler = (1.5708, 0, 0)
bpy.context.collection.objects.link(cam)
s = bpy.context.scene
s.camera = cam
try:
    s.render.engine = 'BLENDER_EEVEE_NEXT'; s.eevee.taa_render_samples = 16
except Exception:
    pass
s.render.resolution_x = s.render.resolution_y = 640
s.render.filepath = CHECK
bpy.ops.render.render(write_still=True)

bpy.ops.object.select_all(action='DESELECT')
for p in parts:
    p.select_set(True)
bpy.context.view_layer.objects.active = parts[0]
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB',
                          use_selection=True, export_yup=True)
print("[export] wrote", OUT, [p.name for p in parts])
