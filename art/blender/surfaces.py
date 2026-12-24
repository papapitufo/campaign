# Shared Blender materials. Needs ROOT set by the caller.
import bpy
import os; ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def ramp(nt, a, b, ca, cb):
    r = nt.nodes.new("ShaderNodeValToRGB")
    r.color_ramp.elements[0].position, r.color_ramp.elements[1].position = a, b
    r.color_ramp.elements[0].color, r.color_ramp.elements[1].color = ca, cb
    return r
def mix(nt, f, a, b):
    m = nt.nodes.new("ShaderNodeMix"); m.data_type = "RGBA"
    for sock, v in ((m.inputs[0], f), (m.inputs[6], a), (m.inputs[7], b)):
        if hasattr(v, "is_output"): nt.links.new(v, sock)
        else: sock.default_value = v
    return m.outputs[2]
def noise(nt, scale, detail=6):
    c = nt.nodes.new("ShaderNodeTexCoord"); n = nt.nodes.new("ShaderNodeTexNoise")
    n.inputs["Scale"].default_value = scale; n.inputs["Detail"].default_value = detail
    nt.links.new(c.outputs["Object"], n.inputs["Vector"]); return n.outputs[0]
def material(name, col, rough, metal=0.0, wear=None, salt=0.0, tex=None, bump=0.15, tile=6.0, grit=0.0):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree
    p = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    c = (*col, 1)
    grime = ramp(nt, 0.35, 0.72, (0.45, 0.42, 0.38, 1), (1, 1, 1, 1)); nt.links.new(noise(nt, 5), grime.inputs[0])
    mul = nt.nodes.new("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"; mul.inputs[0].default_value = 0.8
    mul.inputs[6].default_value = c; nt.links.new(grime.outputs[0], mul.inputs[7]); out = mul.outputs[2]
    if grit:
        co = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (34, 34, 2.2); nt.links.new(co.outputs["Object"], mp.inputs[0])
        st = nt.nodes.new("ShaderNodeTexNoise"); st.inputs["Scale"].default_value = 1; st.inputs["Detail"].default_value = 5; nt.links.new(mp.outputs[0], st.inputs["Vector"])
        r = ramp(nt, 0.50, 0.74, (0, 0, 0, 1), (grit, grit, grit, 1)); nt.links.new(st.outputs[0], r.inputs[0]); out = mix(nt, r.outputs[0], out, (0.085, 0.066, 0.046, 1))
        ao = nt.nodes.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = 0.05; r = ramp(nt, 0.35, 0.85, (0.75, 0.75, 0.75, 1), (0, 0, 0, 1)); nt.links.new(ao.outputs["AO"], r.inputs[0]); out = mix(nt, r.outputs[0], out, (0.045, 0.036, 0.028, 1))
    if tex:
        co = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (tile,) * 3
        nt.links.new(co.outputs["Object"], mp.inputs[0])
        def img(f, data):
            t = nt.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(f"{ROOT}/assets/textures/{tex}/{f}", check_existing=True)
            t.projection = "BOX"; t.projection_blend = 0.3
            if data: t.image.colorspace_settings.name = "Non-Color"
            nt.links.new(mp.outputs[0], t.inputs[0]); return t.outputs[0]
        h = nt.nodes.new("ShaderNodeRGBToBW"); nt.links.new(img("diffuse.jpg", False), h.inputs[0])
        b = nt.nodes.new("ShaderNodeBump"); b.inputs["Strength"].default_value = 0.5; b.inputs["Distance"].default_value = 0.002
        nt.links.new(h.outputs[0], b.inputs["Height"]); nt.links.new(b.outputs[0], p.inputs["Normal"])
    else:
        b = nt.nodes.new("ShaderNodeBump"); b.inputs["Strength"].default_value = bump; b.inputs["Distance"].default_value = 0.002
        nt.links.new(noise(nt, 90), b.inputs["Height"]); nt.links.new(b.outputs[0], p.inputs["Normal"])
    if wear: # chipped edges: compare the true normal with a bevelled one
        g = nt.nodes.new("ShaderNodeNewGeometry"); bv = nt.nodes.new("ShaderNodeBevel"); bv.inputs[0].default_value = 0.005
        d = nt.nodes.new("ShaderNodeVectorMath"); d.operation = "DOT_PRODUCT"
        nt.links.new(g.outputs["Normal"], d.inputs[0]); nt.links.new(bv.outputs[0], d.inputs[1])
        a = nt.nodes.new("ShaderNodeMath"); a.operation = "MULTIPLY_ADD"; a.inputs[1].default_value = 0.34; a.inputs[2].default_value = -0.120
        nt.links.new(noise(nt, 42, 9), a.inputs[0]); s = nt.nodes.new("ShaderNodeMath"); s.operation = "ADD"
        nt.links.new(d.outputs["Value"], s.inputs[0]); nt.links.new(a.outputs[0], s.inputs[1])
        r = ramp(nt, 0.955, 0.985, (1, 1, 1, 1), (0, 0, 0, 1)); nt.links.new(s.outputs[0], r.inputs[0])
        out = mix(nt, r.outputs[0], out, (*wear, 1))
    if salt: # dried tide marks climbing from the ground
        g = nt.nodes.new("ShaderNodeNewGeometry"); xyz = nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(g.outputs["Position"], xyz.inputs[0])
        a = nt.nodes.new("ShaderNodeMath"); a.operation = "MULTIPLY_ADD"; a.inputs[1].default_value = 0.55; nt.links.new(noise(nt, 9), a.inputs[0]); nt.links.new(xyz.outputs[2], a.inputs[2])
        r = ramp(nt, 0.36, 0.74, (salt, salt, salt, 1), (0, 0, 0, 1)); nt.links.new(a.outputs[0], r.inputs[0])
        out = mix(nt, r.outputs[0], out, (0.50, 0.47, 0.42, 1))
    nt.links.new(out, p.inputs["Base Color"])
    rr = nt.nodes.new("ShaderNodeMapRange"); rr.inputs[3].default_value = max(0.05, rough - 0.14); rr.inputs[4].default_value = min(1, rough + 0.14)
    nt.links.new(noise(nt, 14), rr.inputs[0]); nt.links.new(rr.outputs[0], p.inputs["Roughness"]); p.inputs["Metallic"].default_value = metal
    return m
def emit(name, col, power):
    m = bpy.data.materials.new(name); m.use_nodes = True
    p = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    p.inputs["Base Color"].default_value = (*col, 1); p.inputs["Emission Color"].default_value = (*col, 1); p.inputs["Emission Strength"].default_value = power
    return m
