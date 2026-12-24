# Runs inside longshore.py ("game" argument): the five guns, then three detail levels of every joint
# with all materials folded into vertex colour (r = edge wear, g = material number / 16). Faces -Z in Godot.
IDS = ["paint", "sulphur", "graphite", "steel", "chrome", "rubber", "glass", "marking", "stencil", "wire_red", "amber", "tone"]
J.pop("gun"); parts["g2"] = parts.pop("gun")
for i in (0, 1, 3, 4): parts["g%d" % i] = []
def grip(g): add(g, prism("side", [(-0.022, 0.040), (0.026, 0.040), (0.050, -0.070), (0.008, -0.078)], -0.017, 0.017), RUBBER, 0.006)
def stock(g, z=0.0): add(g, prism("side", [(0.100, 0.105 + z), (0.290, 0.108 + z), (0.300, 0.004), (0.272, -0.002), (0.230, 0.052), (0.100, 0.056)], -0.019, 0.019), GRAPH, 0.006, cuts=[boxo((0.1, 0.070, 0.018), (0, 0.195, 0.083 + z))])
# 0 Pip: slab pistol
grip("g0"); add("g0", prism("side", [(0.055, 0.044), (0.055, 0.092), (0.030, 0.108), (-0.165, 0.108), (-0.190, 0.092), (-0.190, 0.050), (-0.060, 0.036), (0.030, 0.034)], -0.022, 0.022), PAINT, 0.005, cuts=[boxo((0.1, 0.007, 0.030), (0, 0.040 - i * 0.013, 0.094)) for i in range(4)])
rod("g0", (0, -0.17, 0.080), (0, -0.215, 0.080), 0.013, STEEL); box("g0", (0.046, 0.070, 0.010), (0, -0.090, 0.070), SULPH, 0.002); box("g0", (0.010, 0.016, 0.012), (0, -0.165, 0.112), GRAPH, 0.002); box("g0", (0.030, 0.090, 0.018), (0, -0.115, 0.040), GRAPH, 0.004)
# 1 Scatterbell: flared mouth, fat pump
grip("g1"); stock("g1"); add("g1", prism("side", [(0.105, 0.046), (0.105, 0.112), (0.040, 0.128), (-0.170, 0.128), (-0.190, 0.040), (-0.040, 0.030)], -0.036, 0.036), PAINT, 0.006, cuts=[boxo((0.02, 0.100, 0.034), (0.038, -0.080, 0.086))])
box("g1", (0.066, 0.094, 0.028), (0, -0.080, 0.086), STEEL); rod("g1", (0, -0.18, 0.096), (0, -0.40, 0.096), 0.030, GRAPH); rod("g1", (0, -0.40, 0.096), (0, -0.50, 0.096), 0.030, SULPH, r2=0.072, bevel=0.003, n=36); rod("g1", (0, -0.498, 0.096), (0, -0.504, 0.096), 0.060, RUBBER, bevel=0.0, n=36); rod("g1", (0, -0.496, 0.096), (0, -0.507, 0.096), 0.026, RUBBER, bevel=0, n=30)
rod("g1", (0, -0.17, 0.044), (0, -0.40, 0.044), 0.018, STEEL); box("g1", (0.066, 0.130, 0.052), (0, -0.270, 0.048), RUBBER, 0.008, cuts=[boxo((0.1, 0.007, 0.012), (0, -0.225 - i * 0.022, 0.024)) for i in range(5)])
# 2 Chatterbox: the carbine from the studio renders
box("g2", (0.054, 0.060, 0.008), (0, -0.020, 0.112), SULPH, 0.002)
# 3 Longwave: marksman rifle, slotted handguard, box magazine, 4x scope
grip("g3"); stock("g3"); add("g3", prism("side", [(0.105, 0.048), (0.105, 0.108), (0.020, 0.122), (-0.220, 0.122), (-0.230, 0.050), (-0.060, 0.034)], -0.025, 0.025), PAINT, 0.005, cuts=[boxo((0.02, 0.080, 0.026), (0.027, -0.070, 0.088))])
box("g3", (0.046, 0.076, 0.022), (0, -0.070, 0.088), STEEL, 0.003)
add("g3", prism("side", [(-0.225, 0.056), (-0.225, 0.114), (-0.500, 0.110), (-0.512, 0.100), (-0.512, 0.066), (-0.500, 0.058)], -0.024, 0.024), GRAPH, 0.005, cuts=[boxo((0.1, 0.036, 0.014), (0, -0.265 - i * 0.052, 0.088)) for i in range(5)])
rod("g3", (0, -0.22, 0.085), (0, -0.755, 0.085), 0.0105, STEEL); rod("g3", (0, -0.560, 0.085), (0, -0.592, 0.085), 0.017, GRAPH); box("g3", (0.008, 0.016, 0.026), (0, -0.576, 0.108), GRAPH, 0.002)
rod("g3", (0, -0.735, 0.085), (0, -0.808, 0.085), 0.0165, GRAPH); [box("g3", (0.036, 0.007, 0.010), (0, -0.752 - i * 0.016, 0.085), RUBBER, 0) for i in range(3)]
# 4 Needle: long bolt-action, fluted barrel, slotted brake, folded bipod, 8x scope
grip("g4"); stock("g4"); add("g4", prism("side", [(0.105, 0.040), (0.105, 0.108), (0.030, 0.124), (-0.200, 0.124), (-0.420, 0.092), (-0.430, 0.054), (-0.270, 0.040), (-0.060, 0.028)], -0.028, 0.028), PAINT, 0.006)
rod("g4", (0, 0.060, 0.106), (0, -0.215, 0.106), 0.021, STEEL); rod("g4", (0, -0.21, 0.092), (0, -0.950, 0.086), 0.0175, GRAPH, r2=0.0115)
rod("g4", (0, -0.925, 0.086), (0, -1.012, 0.086), 0.020, STEEL); [box("g4", (0.044, 0.010, 0.013), (0, -0.944 - i * 0.021, 0.086), RUBBER, 0) for i in range(3)]
box("g4", (0.034, 0.080, 0.060), (0, -0.105, 0.010), GRAPH, 0.005)
for x in (-0.024, 0.024): rod("g4", (x, -0.400, 0.052), (x, -0.640, 0.050), 0.006, STEEL); rod("g4", (x, -0.640, 0.050), (x, -0.665, 0.050), 0.010, RUBBER)
box("g4", (0.062, 0.026, 0.022), (0, -0.398, 0.054), GRAPH, 0.003)
rod("g4", (0.018, 0.030, 0.106), (0.070, 0.042, 0.086), 0.006, STEEL); rod("g4", (0.066, 0.041, 0.088), (0.086, 0.046, 0.081), 0.012, RUBBER)
# telescopic sights: tube, flared ends, glass, turrets, two rings
for g, h, back, front, r in (("g3", 0.163, 0.030, -0.215, 0.026), ("g4", 0.176, 0.060, -0.300, 0.033)):
    rod(g, (0, back, h), (0, front, h), 0.0155, GRAPH); rod(g, (0, back + 0.004, h), (0, back - 0.052, h), r * 0.82, GRAPH); rod(g, (0, back - 0.052, h), (0, back - 0.075, h), r * 0.82, GRAPH, r2=0.0155)
    rod(g, (0, front + 0.078, h), (0, front + 0.050, h), 0.0155, GRAPH, r2=r); rod(g, (0, front + 0.050, h), (0, front - 0.004, h), r, GRAPH); rod(g, (0, front - 0.004, h), (0, front - 0.006, h), r * 0.86, GLASS, bevel=0); rod(g, (0, back + 0.004, h), (0, back + 0.006, h), r * 0.68, GLASS, bevel=0)
    m = (back + front) / 2; rod(g, (0, m, h), (0, m, h + 0.032), 0.012, STEEL); rod(g, (0, m, h), (0.031, m, h), 0.012, STEEL)
    for y in (m + 0.045, m - 0.045): rod(g, (0, y + 0.008, h), (0, y - 0.008, h), 0.0195, STEEL); box(g, (0.020, 0.018, h - 0.128), (0, y, (h + 0.112) / 2), STEEL, 0.002)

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
