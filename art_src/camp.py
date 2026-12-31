# blender -b --factory-startup -P camp.py -- ПАПКА [часть/всего | имена] : модели лагеря из camp_kit.py -> c_*.bin и твёрдые коробки col_camp_*.json
import sys, os, json; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); A_ = sys.argv[sys.argv.index('--') + 1:]; OUT = A_[0]
import numpy as np, bpy, camp_kit, duel_kit, arena_kit, quest_kit, wear_kit, quest_land, lobby_kit, casino_kit, tact_kit, mess_kit, wild_kit; from kit import Kit, write, bake
HERE = os.path.dirname(os.path.abspath(__file__)); bpy.ops.wm.read_factory_settings(use_empty=True); SC = {k: v['scale'] for k, v in json.load(open(HERE + '/mats.json', encoding='utf8')).items()}; M = camp_kit.M; N = list(M); W = A_[1:]
if W and '/' in W[0]: a, b = map(int, W[0].split('/')); W = N[a::b]
WIND = dict(pine0=(9, .10), pine1=(9, .10), pine2=(9, .10), pine3=(9, .10), bush=(1.2, .05), fern=(.6, .08), tent=(2, .0))
for n in W or N:
    K = Kit(SC); h = WIND.get(n); (K.sway(h[1] / .1 / h[0] ** 1.5, (0, 0, 0)) if h and h[1] else None)
    try: M[n](K)
    except Exception as e: import traceback; print('Error', n, repr(e), traceback.extract_tb(e.__traceback__)[-1].lineno); continue
    miss = {m for g in K.g.values() for t in g for m in (t[0] if isinstance(t[0], list) else [t[0]])} - set(SC)
    if miss: print('НЕТ МАТЕРИАЛОВ', n, miss)
    obs = [K.mesh(k) for k in K.g]; z = max(max(o.dimensions) for o in obs); [bake(o, min(1.6, max(.35, z * .13)), 14) for o in obs]; write(f'{OUT}/c_{n}.bin', obs, light=('warm', 'dark')); [bpy.data.objects.remove(o) for o in obs]; bx = []
    for V, _ in K.col: c = V.mean(0); bx.append([round(float(q), 4) for q in (*c, *(V[1] - V[0]), *(V[2] - V[0]), *(V[4] - V[0]))])
    json.dump(bx, open(f'{OUT}/col_{n}.json', 'w'))
if any(n.startswith('g_') for n in W): tact_kit.save_pts(HERE + '/../art/tact/guns.json')
