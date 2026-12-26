# bake.py: общий расчёт света для карт. Комната получает карту света, мебель свет в вершинах; два настроения: warm обычный, dark авария
import numpy as np, bpy, json, os, time
from kit import write, write_col
from mathutils import Vector
rgb = lambda h: tuple((int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4))
def mats(here): return json.load(open(here + '/mats.json'))
def bake(name, K, LIGHTS, INFO, OUT, HERE, SZ, SPP, sep=(), gain=1.):   # LIGHTS: (вид, точка, цвет, сила warm, сила dark, радиус) ; вид point | (area: ширина, высота, направление)
    T0 = time.time(); MATS = mats(HERE); room, props = K.mesh('room'), K.mesh('props'); ex = [K.mesh(q) for q in sep]; write_col(f'{OUT}/{name}_col.bin', K); json.dump(INFO, open(f'{HERE}/../art/{name}.json', 'w'), ensure_ascii=False); print('СЦЕНА', name, sum(len(o.data.polygons) for o in (room, props)), 'граней')
    S = bpy.context.scene; S.render.engine = 'CYCLES'; C = S.cycles; C.samples = SPP; C.use_denoising = False; C.max_bounces = 5; C.caustics_reflective = C.caustics_refractive = False; C.sample_clamp_indirect = 4; pr = bpy.context.preferences.addons['cycles'].preferences; pr.compute_device_type = 'OPTIX'; pr.get_devices(); [setattr(d, 'use', d.type == 'OPTIX') for d in pr.devices]; C.device = 'GPU'
    for o in ex: o.hide_render = True
    room.data.uv_layers.new(name='LM'); room.data.uv_layers.active = room.data.uv_layers['LM']; bpy.context.view_layer.objects.active = room; room.select_set(True); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=.0012, area_weight=0, correct_aspect=False); bpy.ops.object.mode_set(mode='OBJECT'); print('РАЗВЁРТКА', round(time.time() - T0, 1))
    img = bpy.data.images.new('lm', SZ, SZ, float_buffer=True); img.colorspace_settings.name = 'Non-Color'
    for m in bpy.data.materials:
        m.use_nodes = True; n = m.node_tree; n.nodes.clear(); b = n.nodes.new('ShaderNodeBsdfDiffuse'); o = n.nodes.new('ShaderNodeOutputMaterial'); n.links.new(b.outputs[0], o.inputs[0]); b.inputs[0].default_value = (*rgb(MATS[m.name]['avg']), 1); t = n.nodes.new('ShaderNodeTexImage'); t.image = img; n.nodes.active = t
    for l in ('warm', 'dark'): [q.data.color_attributes.new(l, 'FLOAT_COLOR', 'CORNER') for q in [props] + ex]
    B = lambda p: (p[0], -p[2], p[1]); wd = bpy.data.worlds.new('w'); S.world = wd; wd.use_nodes = True; wd.node_tree.nodes['Background'].inputs[0].default_value = (0, 0, 0, 1); Lo = []
    for mi, mood in enumerate(('warm', 'dark')):
        [bpy.data.objects.remove(q) for q in Lo]; Lo.clear()
        for k, p, col, w0, w1, r in LIGHTS:
            w = w0 * gain if mi == 0 else w1; c = col if isinstance(col, str) else col[mi]
            if w <= 0: continue
            l = bpy.data.lights.new('l', 'POINT' if k == 'point' else 'AREA'); l.energy = w; l.color = rgb(c); q = bpy.data.objects.new('l', l); q.location = B(p)
            if k == 'point': l.shadow_soft_size = r
            else: l.shape = 'RECTANGLE'; l.size, l.size_y = r[:2]; q.rotation_euler = Vector(B(r[2])).to_track_quat('-Z', 'Y').to_euler()
            S.collection.objects.link(q); Lo.append(q)
        bpy.ops.object.select_all(action='DESELECT'); room.select_set(True); bpy.context.view_layer.objects.active = room; C.samples = SPP; bpy.ops.object.bake(type='DIFFUSE', pass_filter={'DIRECT', 'INDIRECT'}, margin=6, target='IMAGE_TEXTURES')
        img.filepath_raw = f'{OUT}/{name}_{mood}_raw.exr'; img.file_format = 'OPEN_EXR'; img.save(); room.select_set(False)
        for q in [props] + ex: q.select_set(True); q.hide_render = False; q.data.color_attributes.active_color = q.data.color_attributes[mood]
        bpy.context.view_layer.objects.active = props; C.samples = SPP * 2; bpy.ops.object.bake(type='DIFFUSE', pass_filter={'DIRECT', 'INDIRECT'}, target='VERTEX_COLORS')
        for q in ex: q.hide_render = True
        print('СВЕТ', mood, round(time.time() - T0, 1))
    S.use_nodes = True; nt = S.node_tree
    for mood in ('warm', 'dark'):
        nt.nodes.clear(); i = nt.nodes.new('CompositorNodeImage'); i.image = bpy.data.images.load(f'{OUT}/{name}_{mood}_raw.exr'); i.image.colorspace_settings.name = 'Non-Color'; d = nt.nodes.new('CompositorNodeDenoise'); c = nt.nodes.new('CompositorNodeComposite'); nt.links.new(i.outputs[0], d.inputs[0]); nt.links.new(d.outputs[0], c.inputs[0]); S.render.resolution_x = S.render.resolution_y = SZ; S.render.resolution_percentage = 100; S.view_settings.view_transform = 'Raw'; S.render.image_settings.file_format = 'OPEN_EXR'; S.render.image_settings.color_depth = '16'; S.render.filepath = f'{OUT}/lm_{name}_{mood}.exr'
        cam = bpy.data.objects.get('c') or bpy.data.objects.new('c', bpy.data.cameras.new('c')); S.collection.objects.link(cam) if not cam.users_collection else None; S.camera = cam; bpy.ops.render.render(write_still=True)
    write(f'{OUT}/{name}_room.bin', [room], True); write(f'{OUT}/{name}_props.bin', [props], light=('warm', 'dark'))
    for o in ex: write(f'{OUT}/{name}_{o.name}.bin', [o], light=('warm', 'dark'))
    print('ВСЕГО', round(time.time() - T0, 1), 'с')
