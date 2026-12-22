import bpy, os, math
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
os.makedirs(OUT, exist_ok=True)

def clear():
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete()
    for d in (bpy.data.meshes, bpy.data.curves):
        pass

def mat(name, color, metallic=0.0, roughness=0.6, emission=None):
    m = bpy.data.materials.new(name); m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color, 1)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1)
        bsdf.inputs["Emission Strength"].default_value = 1.2
    return m

def finish(obj, material, root_name):
    obj.data.materials.append(material)
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True); bpy.context.view_layer.objects.active = obj
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    # export selected only via caller

# 1) GEM (golden crystal)
clear()
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=0.5, location=(0,0,0.6))
gem = bpy.context.active_object; gem.name = "Gem"; gem.scale = (1, 1, 1.6)
bpy.ops.object.transform_apply(scale=True)
gem.data.materials.append(mat("Gold", (1,0.62,0.05), metallic=0.9, roughness=0.25, emission=(1,0.45,0.0)))
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,"gem.glb"), export_format='GLB', use_selection=True)
print("gem done")

# 2) TREE (brown trunk + green cones)
clear()
bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.22, depth=1.4, location=(0,0,0.7))
trunk = bpy.context.active_object; trunk.name="Trunk"; trunk.data.materials.append(mat("Bark",(0.35,0.18,0.08)))
parts=[trunk]
leaf = mat("Leaf",(0.08,0.45,0.12), roughness=0.9)
for i,(z,r) in enumerate([(1.8,1.1),(2.6,0.85),(3.3,0.55)]):
    bpy.ops.mesh.primitive_cone_add(vertices=10, radius1=r, radius2=0.05, depth=1.4, location=(0,0,z))
    c=bpy.context.active_object; c.name=f"Foliage{i}"; c.data.materials.append(leaf); parts.append(c)
bpy.ops.object.select_all(action='DESELECT')
for p in parts: p.select_set(True)
bpy.context.view_layer.objects.active = trunk
bpy.ops.object.join()
bpy.context.active_object.name="Tree"
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,"tree.glb"), export_format='GLB', use_selection=True)
print("tree done")

# 3) ROCK (deformed icosphere, grey)
clear()
bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=0.8, location=(0,0,0.5))
rock=bpy.context.active_object; rock.name="Rock"; rock.scale=(1.3,1.0,0.8)
bpy.ops.object.transform_apply(scale=True)
for v in rock.data.vertices:
    v.co.x += 0.08*math.sin(v.co.y*5); v.co.z += 0.05*math.cos(v.co.x*4)
rock.data.materials.append(mat("Stone",(0.45,0.46,0.48), roughness=0.95))
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT,"rock.glb"), export_format='GLB', use_selection=True)
print("rock done")
