# свет в вершинах для карт: небо, лампы и отсветы считает Cycles, прямое солнце вычитается (его рисует игра). Зовут tact_map.py и mess_map.py
import numpy as np, bpy; from kit import write; from numpy import pi
def light(K, MAT, SC, a, lamps_, SPP, OUT, prefix):   # a: AIR(небо сверху, снизу, сила, (откуда солнце, цвет, сила), цвет ламп)
    miss = {m for gr in K.g.values() for t in gr for m in (t[0] if isinstance(t[0], list) else [t[0]])} - set(SC)
    if miss: print('НЕТ МАТЕРИАЛОВ', miss)
    obs = [K.mesh(k) for k in sorted(K.g)]; print('ЧАСТЕЙ', len(obs), 'граней', sum(len(o.data.polygons) for o in obs))
    # ---------- свет: небо, солнце, лампы -> цвет вершин; прямое солнце вычитается, его считает игра
    hx = lambda h: np.array([(lambda v: v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4)(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4)])
    for m in bpy.data.materials:
        d = MAT[m.name]; m.use_nodes = True; bs = m.node_tree.nodes['Principled BSDF']; bs.inputs['Base Color'].default_value = (*np.clip(hx(d.get('avg') or d.get('color', '888888')) * 1.15, 0, .85), 1); bs.inputs['Roughness'].default_value = 1.; bs.inputs['Specular IOR Level'].default_value = 0.
        if d.get('kind') in ('glow', 'flame', 'fire', 'lamp'): bs.inputs['Emission Color'].default_value = (*hx(d.get('color', 'ffc070')), 1); bs.inputs['Emission Strength'].default_value = min(4., d.get('emit', 2.))
    Sc = bpy.context.scene; Sc.render.engine = 'CYCLES'; cy = Sc.cycles; cy.samples = SPP; cy.max_bounces = 6; cy.diffuse_bounces = 6; cy.sample_clamp_indirect = 4.
    try: Pr = bpy.context.preferences.addons['cycles'].preferences; Pr.compute_device_type = 'OPTIX'; Pr.get_devices(); [setattr(d, 'use', True) for d in Pr.devices]; cy.device = 'GPU'
    except Exception as e: print('без видеокарты', e)
    W = bpy.data.worlds.new('w'); Sc.world = W; W.use_nodes = True; nt = W.node_tree; bg = nt.nodes['Background']; gr = nt.nodes.new('ShaderNodeValToRGB'); tc = nt.nodes.new('ShaderNodeTexCoord'); sp = nt.nodes.new('ShaderNodeSeparateXYZ'); nt.links.new(tc.outputs['Generated'], sp.inputs[0]); nt.links.new(sp.outputs['Z'], gr.inputs[0]); nt.links.new(gr.outputs[0], bg.inputs[0]);  gr.color_ramp.elements[0].color = (*hx(a['low']), 1); gr.color_ramp.elements[1].color = (*hx(a['top']), 1); gr.color_ramp.elements[1].position = .6; bg.inputs[1].default_value = a['sky']
    sun = None
    if a['sun'][2] > 0: ld = bpy.data.lights.new('sun', 'SUN'); ld.energy = a['sun'][2] * pi; ld.angle = .02; ld.color = hx(a['sun'][1]); sun = bpy.data.objects.new('sun', ld); Sc.collection.objects.link(sun); from mathutils import Vector; v = a['sun'][0]; sun.rotation_euler = Vector((v[0], -v[2], v[1])).to_track_quat('Z', 'Y').to_euler()
    lamps = []
    for x, y, z, e in lamps_: ld = bpy.data.lights.new('l', 'POINT'); ld.energy = 330 * e; ld.shadow_soft_size = .12; ld.color = hx(a['lamp']); o = bpy.data.objects.new('l', ld); o.location = (x, -z, y - .28); Sc.collection.objects.link(o); lamps.append(o)
    def twin(o):   # двойник для просчёта: углы граней отступают от стыков, иначе утопленные концы досок чёрные
        me = o.data; n = len(me.loops); vi = np.empty(n, int); me.loops.foreach_get('vertex_index', vi); co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', co); p = co.reshape(-1, 3)[vi]; m = len(me.polygons); lt = np.empty(m, int); me.polygons.foreach_get('loop_total', lt); ls = np.empty(m, int); me.polygons.foreach_get('loop_start', ls); fn = np.empty(m * 3); me.polygons.foreach_get('normal', fn); mi = np.empty(m, int); me.polygons.foreach_get('material_index', mi); f = np.repeat(np.arange(m), lt)
        c = np.stack([np.bincount(f, p[:, k], m) for k in range(3)], 1) / lt[:, None]; d = c[f] - p; l = np.linalg.norm(d, axis=1, keepdims=True) + 1e-9; q = p + d * np.minimum(.42, .11 / l) + fn.reshape(-1, 3)[f] * .004; b = bpy.data.meshes.new('t'); b.from_pydata(q.tolist(), [], [list(range(s, s + t)) for s, t in zip(ls, lt)]); [b.materials.append(x) for x in me.materials]; b.polygons.foreach_set('material_index', mi); b.color_attributes.new('dark', 'FLOAT_COLOR', 'CORNER'); t = bpy.data.objects.new('t' + o.name, b); Sc.collection.objects.link(t); return t
    PF = [None]
    def bake(obs):
        for o in obs: ca = o.data.color_attributes; ca.active_color = ca['dark']
        bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in obs]; bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.bake(type='DIFFUSE', pass_filter=PF[0], target='VERTEX_COLORS'); o_ = []
        for o in obs: q = np.empty(len(o.data.loops) * 4); o.data.color_attributes['dark'].data.foreach_get('color', q); o_.append(q.reshape(-1, 4)[:, :3])
        return o_
    for o in obs: o.data.color_attributes.new('dark', 'FLOAT_COLOR', 'CORNER')
    REAL = obs; obs = [twin(o) for o in REAL]; PF[0] = {'DIRECT', 'INDIRECT'}; full = bake(obs)
    if sun: bg.inputs[1].default_value = 0; [setattr(o, 'hide_render', True) for o in lamps]; [setattr(m.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'], 'default_value', 0) for m in bpy.data.materials]; PF[0] = {'DIRECT'}; cy.samples = max(16, SPP // 3); only = bake(obs); full = [np.clip(f - s, 0, None) for f, s in zip(full, only)]
    obs = REAL; full = [f * .78 + (f @ np.array([.3, .59, .11]))[:, None] * .22 for f in full]; P_, N_, Q_ = [], [], []
    for o, f in zip(obs, full): me = o.data; n = len(me.loops); vi = np.empty(n, int); me.loops.foreach_get('vertex_index', vi); co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', co); nn = np.empty(n * 3); me.corner_normals.foreach_get('vector', nn); P_.append(co.reshape(-1, 3)[vi]); N_.append(nn.reshape(-1, 3))
    key = np.c_[np.round(np.concatenate(P_) * 50), np.round(np.concatenate(N_) * 3)].astype(int); _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.ravel(); F = np.concatenate(full); n = inv.max() + 1; cnt = np.bincount(inv, minlength=n); M = np.stack([np.bincount(inv, F[:, c], n) / cnt for c in range(3)], 1)[inv]; o0 = 0; print('СВЕТ средний', M.mean(0).round(3), 'предел', np.percentile(M, 99).round(2))
    for o, f in zip(obs, full): q = np.ones((len(f), 4)); q[:, :3] = np.clip(M[o0:o0 + len(f)], 0, 8); o0 += len(f); o.data.color_attributes['dark'].data.foreach_set('color', q.ravel()); write(f'{OUT}/{prefix}_{o.name}.bin', [o], light=('warm', 'dark'))
