# Runs inside longshore.py ("game" argument): the five guns, then three detail levels of every joint
# with all materials folded into vertex colour (r = edge wear, g = material number / 16). Faces -Z in Godot.
TONE = emit("tone", (0.3, 0.9, 1.0), 4.0)
IDS = ["paint", "sulphur", "graphite", "steel", "chrome", "rubber", "glass", "marking", "stencil", "wire_red", "amber", "tone"]
J.pop("gun"); parts["g2"] = parts.pop("gun")
for i in (0, 1, 3, 4): parts["g%d" % i] = []
def grip(g): add(g, prism("side", [(-0.022, 0.040), (0.026, 0.040), (0.050, -0.070), (0.008, -0.078)], -0.017, 0.017), RUBBER, 0.006)
def stock(g, z=0.0): add(g, prism("side", [(0.100, 0.105 + z), (0.290, 0.108 + z), (0.300, 0.004), (0.272, -0.002), (0.230, 0.052), (0.100, 0.056)], -0.019, 0.019), GRAPH, 0.006, cuts=[boxo((0.1, 0.070, 0.018), (0, 0.195, 0.083 + z))])
# 0 Pip: slab pistol
grip("g0"); add("g0", prism("side", [(0.055, 0.044), (0.055, 0.092), (0.030, 0.108), (-0.165, 0.108), (-0.190, 0.092), (-0.190, 0.050), (-0.060, 0.036), (0.030, 0.034)], -0.022, 0.022), PAINT, 0.005, cuts=[boxo((0.1, 0.007, 0.030), (0, 0.040 - i * 0.013, 0.094)) for i in range(4)])
rod("g0", (0, -0.17, 0.080), (0, -0.215, 0.080), 0.013, STEEL); box("g0", (0.046, 0.070, 0.010), (0, -0.090, 0.070), TONE, 0.002); box("g0", (0.010, 0.016, 0.012), (0, -0.165, 0.112), GRAPH, 0.002); box("g0", (0.030, 0.090, 0.018), (0, -0.115, 0.040), GRAPH, 0.004)
# 1 Scatterbell: flared mouth, fat pump
grip("g1"); stock("g1"); add("g1", prism("side", [(0.105, 0.046), (0.105, 0.112), (0.040, 0.128), (-0.170, 0.128), (-0.190, 0.040), (-0.040, 0.030)], -0.036, 0.036), PAINT, 0.006, cuts=[boxo((0.02, 0.100, 0.034), (0.038, -0.080, 0.086))])
box("g1", (0.066, 0.094, 0.028), (0, -0.080, 0.086), STEEL); rod("g1", (0, -0.18, 0.096), (0, -0.40, 0.096), 0.030, GRAPH); rod("g1", (0, -0.40, 0.096), (0, -0.50, 0.096), 0.030, SULPH, r2=0.072, bevel=0.003, n=36); rod("g1", (0, -0.498, 0.096), (0, -0.504, 0.096), 0.060, RUBBER, bevel=0.0, n=36); rod("g1", (0, -0.496, 0.096), (0, -0.507, 0.096), 0.026, TONE, bevel=0, n=30)
rod("g1", (0, -0.17, 0.044), (0, -0.40, 0.044), 0.018, STEEL); box("g1", (0.066, 0.130, 0.052), (0, -0.270, 0.048), RUBBER, 0.008, cuts=[boxo((0.1, 0.007, 0.012), (0, -0.225 - i * 0.022, 0.024)) for i in range(5)])
# 2 Chatterbox: the carbine from the studio renders
box("g2", (0.054, 0.060, 0.008), (0, -0.020, 0.112), TONE, 0.002)
# 3 Longwave: twin rails instead of a barrel
grip("g3"); stock("g3"); add("g3", prism("side", [(0.105, 0.048), (0.105, 0.108), (0.020, 0.126), (-0.260, 0.126), (-0.300, 0.106), (-0.300, 0.052), (-0.060, 0.034)], -0.027, 0.027), PAINT, 0.005, cuts=[boxo((0.1, 0.034, 0.016), (0, -0.140 - i * 0.050, 0.088)) for i in range(3)])
for z in (0.064, 0.106): add("g3", prism("side", [(-0.290, z - 0.011), (-0.290, z + 0.011), (-0.760, z + 0.009), (-0.800, z), (-0.760, z - 0.009)], -0.013, 0.013), GRAPH, 0.003)
for i in range(4): box("g3", (0.034, 0.026, 0.064), (0, -0.360 - i * 0.110, 0.085), STEEL, 0.004); box("g3", (0.012, 0.070, 0.008), (0, -0.415 - i * 0.110, 0.085), TONE, 0.001)
rod("g3", (0, 0.010, 0.158), (0, -0.200, 0.158), 0.021, GRAPH); rod("g3", (0, -0.150, 0.158), (0, -0.206, 0.158), 0.027, GRAPH); rod("g3", (0, -0.205, 0.158), (0, -0.208, 0.158), 0.022, GLASS, bevel=0); box("g3", (0.020, 0.060, 0.026), (0, -0.080, 0.132), STEEL); add("g3", prism("side", [(-0.080, 0.040), (-0.140, 0.040), (-0.150, -0.050), (-0.092, -0.056)], -0.016, 0.016), GRAPH, 0.004)
# 4 Needle: one very long shot
grip("g4"); stock("g4"); add("g4", prism("side", [(0.105, 0.040), (0.105, 0.112), (0.030, 0.134), (-0.200, 0.134), (-0.270, 0.106), (-0.270, 0.058), (-0.060, 0.028)], -0.031, 0.031), PAINT, 0.006)
rod("g4", (0, -0.26, 0.086), (0, -0.98, 0.086), 0.017, STEEL, r2=0.0095); rod("g4", (0, -0.26, 0.086), (0, -0.40, 0.086), 0.028, GRAPH)
for i in range(4): rod("g4", (0, -0.440 - i * 0.060, 0.086), (0, -0.462 - i * 0.060, 0.086), 0.034 - i * 0.003, [GRAPH, TONE][i % 2], n=32)
rod("g4", (0, -0.955, 0.086), (0, -1.010, 0.086), 0.020, GRAPH); rod("g4", (0, 0.030, 0.176), (0, -0.230, 0.176), 0.024, GRAPH); rod("g4", (0, -0.160, 0.176), (0, -0.245, 0.176), 0.034, GRAPH); rod("g4", (0, -0.244, 0.176), (0, -0.247, 0.176), 0.028, GLASS, bevel=0)
for y in (-0.03, -0.13): box("g4", (0.022, 0.024, 0.040), (0, y, 0.146), STEEL)
rod("g4", (0.030, 0.030, 0.100), (0.075, 0.040, 0.090), 0.007, STEEL); rod("g4", (0.070, 0.039, 0.091), (0.088, 0.043, 0.087), 0.012, RUBBER)

bpy.context.view_layer.update()
SPIN = Matrix.Rotation(math.pi, 4, "Z"); out = []
size = {}
for ps in parts.values():
    for o in ps: size[o] = max(o.dimensions)
for lod in range(3):
    total = 0
    for ps in parts.values():
        for o in ps:
            for m in o.modifiers:
                if m.type == "BEVEL" and lod: m.segments = 1; m.show_viewport = lod == 1
                if m.type == "BOOLEAN" and lod == 2: m.show_viewport = False
            if o.type == "CURVE" and o.data.bevel_depth: o.data.bevel_resolution = [2, 0, 0][lod]; o.data.resolution_u = [6, 3, 2][lod]
            if o.type == "MESH" and lod and len(o.data.vertices) >= 40 and "dec" not in o.modifiers and not any(m.type == "BOOLEAN" for m in o.modifiers): # thin out round parts
                m = o.modifiers.new("dec", "DECIMATE"); o.modifiers.move(len(o.modifiers) - 1, 0); m.decimate_type = "DISSOLVE"; m.angle_limit = math.radians(16 if lod == 1 else 30)
            elif "dec" in o.modifiers: o.modifiers["dec"].angle_limit = math.radians(30)
    bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get()
    for n, ps in parts.items():
        at = J[n][1] if n in J else V((0, 0, 0)); made = []
        for o in ps:
            if size[o] < (0, 0.045, 0.085)[lod] or (lod and o.type == "FONT"): continue
            me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), depsgraph=dg); me.transform(SPIN @ Matrix.Translation(-at) @ o.matrix_world)
            if not me.polygons: continue
            idx = IDS.index(me.materials[0].name) / 16; ca = me.color_attributes.new("Wear", "FLOAT_COLOR", "CORNER"); two = len(me.materials) > 1
            for f in me.polygons:
                v = 1.0 if two and f.material_index == 1 else 0.0
                for li in f.loop_indices: ca.data[li].color = (v, idx, 0, 1)
                f.material_index = 0
            me.materials.clear(); q = bpy.data.objects.new("m", me); sc.collection.objects.link(q); made.append(q)
        if not made: continue
        bpy.ops.object.select_all(action="DESELECT")
        for q in made: q.select_set(True)
        bpy.context.view_layer.objects.active = made[0]; bpy.ops.object.join(); q = bpy.context.object; q.name = q.data.name = "L%d_%s" % (lod, n); out.append(q)
        if n in J: total += sum(len(f.vertices) - 2 for f in q.data.polygons)
    print("LOD", lod, "robot tris", total)
bpy.ops.object.select_all(action="DESELECT")
for q in out: q.select_set(True)
bpy.ops.export_scene.gltf(filepath=f"{ROOT}/assets/characters/longshore_game.glb", use_selection=True, export_apply=False, export_vertex_color="ACTIVE", export_materials="NONE", export_animations=False)
print("DONE")
