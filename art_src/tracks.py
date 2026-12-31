"""tracks.py : пять трасс для гонок. Кривая по точкам -> полотно, обочины, ограда, земля, расстановка вещей. Без Blender.
python tracks.py [имена] [--plan ПАПКА]  ->  art_src/trk_*.bin (сетки) и ../art/trk_*.json (кривая и вещи)"""
import sys, os, json, struct, numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); STEP = 1.5; pi = np.pi
# точка: (x, z, y, полуширина). Старт в точке 0, едем по порядку. rail: участки без ограды; gap: провалы (от, до) в номерах точек
T = dict(
 grave=dict(name='Тихий погост', laps=3, side=4.0, bank=.9, rail=1, terrain=dict(hill=5.0, freq=.021, far=60), pts=[
    (0, 0, 0, 7), (42, 0, 0, 7), (84, -3, 0, 6.5), (113, -22, 0, 6.5), (112, -52, 1, 6), (86, -70, 3, 6), (74, -96, 6, 6), (92, -124, 9, 6), (70, -150, 11, 6.5), (32, -148, 11, 6.5), (6, -124, 8, 6), (-8, -94, 4, 6), (-38, -84, 2, 6), (-70, -100, 1, 6), (-98, -80, 0, 6), (-90, -48, 0, 6), (-104, -20, 0, 6.5), (-78, 0, 0, 7), (-40, 0, 0, 7)],
    branch=[dict(a=5.25, b=9.75, pts=[(56, -88, 3.6, 3.6), (36, -112, 6.6, 3.6)], side=.8, tag='crypt')],
    ramps=[(9.9, 0, 6, 5, 1.0), (2.2, -3.2, 3, 4, .8), (13.3, 2.6, 3, 4, .8)], pads=[(11.2, 0), (15.6, -2), (4.4, 3)], boxes=[2.8, 7.6, 12.4, 16.2],
    hz=[('cross', 'jack', 7.0, 0, .9, 4.6, 4.6, 0, 1.), ('cross', 'jack', 14.35, 0, .9, 4.6, 5.2, 2, 1.), ('pop', 'hand', 17.2, -3.4, 1., 0, 3.6, 0, 1.), ('pop', 'hand', 17.35, .4, 1., 0, 3.6, 1.2, 1.), ('pop', 'hand', 17.5, 4.0, 1., 0, 3.6, 2.4, 1.), ('pop', 'hand', 1.5, 3.2, 1., 0, 4.2, 0, 1.), ('pop', 'hand', 1.62, -3.0, 1., 0, 4.2, 2.1, 1.)]),
 swamp=dict(name='Ведьмино болото', laps=3, side=3.0, bank=.8, rail=1, terrain=dict(hill=2.2, freq=.03, far=45, water=-1.1), pts=[
    (0, 0, 0, 6.5), (0, -40, 0, 6.5), (-6, -78, .4, 6), (-34, -100, .6, 6), (-66, -88, .4, 5.5), (-84, -112, .8, 5.5), (-72, -146, 2, 5.5), (-34, -158, 5, 5.5), (4, -150, 9, 6), (36, -140, 11, 6.5), (76, -128, 1.5, 7.5), (106, -110, .6, 7), (120, -78, .4, 6), (98, -56, .4, 5.5), (66, -64, .6, 5.5), (50, -36, .5, 5.5), (72, -6, .4, 5.5), (68, 32, .2, 6), (36, 52, 0, 6.5), (6, 36, 0, 6.5)],
    gap=[(9.12, 9.62)], glide=[(8.6, 10.2)], deck=[(1.6, 3.2), (12.4, 14.4)], branch=[dict(a=3.3, b=6.2, pts=[(-50, -118, .5, 3.4)], side=0, deck=1, tag='pier')],
    ramps=[(4.5, 2.4, 3, 4, .8), (17.2, -2.5, 3, 4, .8)], pads=[(8.7, 0), (12.8, 0), (16.3, 2)], boxes=[2.6, 7.3, 11.3, 15.6, 18.6],
    hz=[('swing', 'h_log', 14.8, 0, 1.0, 8.4, 4.4, 0, 1.), ('swing', 'h_log', 15.1, 0, 1.0, 8.4, 4.4, 1.6, 1.), ('pop', 'h_tent', 2.2, -3, 1.1, 0, 4.4, 0, 1.), ('pop', 'h_tent', 2.35, 2.8, 1.1, 0, 4.4, 2.2, 1.), ('pop', 'h_tent', 13.5, 0, 1.1, 0, 3.8, .6, 1.), ('pop', 'h_tent', 17.9, 3, 1.1, 0, 4.0, 1.4, 1.)]),
 kitchen=dict(name='Кухня великана', laps=2, side=3, bank=.7, rail=1, far=0, branch=[dict(a=1.75, b=5.5, pts=[(88, -34, 26, 2.9)], side=0, tag='knife')], bridge=[(8.9, 14.6), (20.7, 41.5)], nopost=(20.5, 42), bare=[(33.4, 36.0), (18.7, 19.4)],
    zones=[('board', 5.5, 8.0), ('stone', 9.4, 14.2), ('floor', 14.2, 19.6), ('yard', 19.6, 21.2), ('leaf', 21.2, 32.5), ('cloud', 32.5, 38.55), ('plank', 38.55, 41.9)], pts=[
    (0, 0, 26, 7), (42, 2, 26, 7), (84, -2, 26, 7), (120, -14, 26, 7), (130, -44, 26, 7), (106, -66, 26, 7), (70, -68, 26, 7.5), (30, -66, 26, 7.5), (0, -72, 26, 7), (-30, -66, 27.5, 6.5), (-70, -58, 13, 7), (-104, -44, 13, 6.5), (-112, -10, 13, 6), (-104, 28, 9, 6), (-84, 58, 2, 6.5),
    (-44, 72, 0, 8), (0, 68, 0, 8), (44, 72, 0, 8), (96, 84, 0, 7.5), (160, 88, 0, 7), (236, 88, 0, 7), (274, 90, .6, 7),
    (312, 90, 5, 6.5), (340, 62, 11.5, 6.5), (312, 34, 18, 6.5), (284, 62, 24.5, 6.5), (312, 90, 31, 6.5), (340, 62, 37.5, 6.5), (312, 34, 44, 6.5), (284, 62, 50.5, 6.5), (312, 90, 57, 6.5), (340, 62, 63.5, 6.5),
    (338, 22, 69, 7), (340, -20, 72, 7.5), (318, -58, 74, 7.5), (280, -72, 75, 7.5), (262, -46, 73, 7), (260, -12, 68, 7), (241, 13, 62, 7), (212, 18, 57, 7), (170, 24, 44, 7.5), (128, 31, 30, 7.5), (86, 36, 26, 7), (36, 35, 26, 6.5), (-22, 32, 26, 6.5), (-52, 27, 26, 6.5), (-62, 13, 26, 6.5), (-52, 0, 26, 6.5), (-28, -1, 26, 7)],
    gap=[(9.16, 9.62), (39.35, 41.05)], glide=[(8.7, 10.2), (39.0, 41.2)], ramps=[(16.0, 0, 4, 4, .9), (4.3, -3, 3.5, 4, .8), (33.6, 0, 5, 4, .9), (18.6, 3, 3.5, 4, .8)], pads=[(8.6, 0), (13.4, 0), (17.6, -2), (20.6, 0), (22.8, 0), (25.2, 0), (27.8, 0), (30.4, 0), (35.4, 0), (38.7, 0)], boxes=[2.4, 7.9, 11.6, 16.7, 21.0, 26.3, 32.4, 36.4, 43.3],
    hz=[('chop', 'giant', 6.05, 0, 1., 4.2, 5.2, 0, 1.), ('chop', 'giant', 6.75, 0, 1., 4.2, 5.2, 2.6, 1.), ('run', 'h_pinw', 17.75, 3.4, .75, 80, 6.0, 0, .36), ('run', 'h_pinw', 17.75, -3.4, .75, 80, 6.0, 3.0, .36), ('cross', 'h_cabb', 3.6, 0, 1.2, 5, 4.4, 0, 1.2), ('cross', 'h_applr', 43.9, 0, 1.0, 5, 5.0, 1, 1.), ('cross', 'h_applr', 7.6, 0, 1.0, 5.4, 4.6, 1, 1.), ('pop', 'h_fork', 12.4, -2.6, 1.1, 0, 4.0, 0, 1.), ('pop', 'h_fork', 12.55, 2.6, 1.1, 0, 4.0, 2.0, 1.), ('cross', 'h_cabb', 28.9, 0, 1.2, 4.4, 4.6, 1.5, 1.2), ('fall', 'p_eggg', 34.6, 0, 1.3, 5, 4.2, 0, .55), ('fall', 'p_eggg', 35.0, 0, 1.3, 5, 4.2, 2.1, .55)]),
 carnival=dict(name='Карнавал Хохотуна', laps=3, side=2.2, bank=1.0, rail=1, terrain=dict(hill=1.2, freq=.02, far=70), pts=[
    (0, 0, 0, 7.5), (48, 0, 0, 7.5), (92, -4, 0, 7), (116, -30, 0, 7), (102, -62, 0, 6.5), (66, -70, 0, 6.5), (30, -74, 0, 7), (-6, -78, 0, 7), (-44, -92, 0, 6.5), (-62, -122, 1.5, 6.5), (-36, -150, 4, 6.5), (4, -148, 7, 6.5), (34, -122, 8.8, 6.5), (36, -84, 9, 6.5), (30, -42, 7.6, 6.5), (4, -28, 4.5, 6.5), (-32, -34, 1.5, 6.5), (-68, -50, 0, 6.5), (-100, -40, 0, 6.5), (-104, -10, 0, 7), (-76, 2, 0, 7.5), (-38, 0, 0, 7.5)],
    branch=[dict(a=2.3, b=4.7, pts=[(92, -38, 0, 3.2)], side=0, tag='mirror')], bridge=[(11.7, 14.9)], ramps=[(6.4, 0, 6, 5, 1.1), (20.4, -3, 3.5, 4, .8), (1.5, 3.5, 3.5, 4, .8)], pads=[(10.4, 0), (14.6, 0), (4.6, 2)], boxes=[2.5, 5.4, 9.2, 13.2, 18.1],
    hz=[('pop', 'h_jack', 7.5, -3.6, 1.2, 0, 3.4, 0, 1.), ('pop', 'h_jack', 7.65, 0, 1.2, 0, 3.4, 1.1, 1.), ('pop', 'h_jack', 7.8, 3.6, 1.2, 0, 3.4, 2.2, 1.), ('cross', 'h_ball', 15.8, 0, 1.0, 4.8, 4.0, 0, 1.), ('cross', 'h_ball', 16.1, 0, 1.0, 4.8, 4.0, 2, 1.), ('swing', 'h_pend', 19.6, 0, 1.1, 8.4, 4.6, 0, 1.)]),
 moon=dict(name='Лунная дорога', laps=3, side=0, bank=1.1, rail=1, bare=[(0, 2.6), (11.3, 12.0), (23.0, 24.0)], branch=[dict(a=19.2, b=22.5, pts=[(-84, 27, 37.4, 2.8)], side=0, tag='star', bare=1)], pts=[
    (0, 0, 40, 7.5), (46, 0, 40, 7.5), (92, -8, 42, 7), (122, -36, 45, 7), (112, -74, 48, 6.5), (74, -88, 50, 6.5), (40, -70, 51, 6.5), (6, -78, 52, 6.5), (-20, -104, 54, 6.5), (-58, -106, 57, 7), (-96, -100, 59, 7), (-136, -76, 43, 8), (-150, -40, 41, 7), (-128, -10, 39, 6.5), (-96, -22, 37, 6.5), (-70, -50, 35, 6.5), (-34, -40, 34, 6.5), (-22, -4, 33.5, 6.5), (-34, 34, 33.5, 6.5), (-68, 46, 35, 6.5), (-98, 42, 36.5, 6.5), (-114, 24, 38, 6.5), (-102, 5, 39.2, 7), (-74, 0, 40, 7.5), (-38, 0, 40, 7.5)],
    gap=[(10.14, 10.66)], glide=[(9.7, 11.2)], ramps=[(6.6, 0, 5, 4, .9), (16.6, 0, 5, 4, .9)], pads=[(2.2, 0), (9.6, 0), (15.4, 0), (23.4, 0)], boxes=[1.7, 5.6, 8.6, 14.6, 18.6],
    hz=[('swing', 'h_pend', 7.6, 0, 1.1, 8.4, 4.8, 0, 1.), ('swing', 'h_pend', 7.95, 0, 1.1, 8.4, 4.8, 1.2, 1.), ('fall', 'p_star', 13.2, 0, 1.3, 5, 3.6, 0, 1.), ('fall', 'p_star', 13.6, 0, 1.3, 5, 3.6, 1.2, 1.), ('fall', 'p_star', 2.8, 0, 1.3, 5, 4.2, 0, 1.), ('fall', 'p_star', 21.6, 0, 1.3, 5, 4.0, 2., 1.)]))
T['mad'] = dict(name='Безумие Хохотуна', laps=3, side=1.1, bank=.8, rail=1, deck=[(7.3, 11.35)], bridge=[(7.3, 11.35)], bare=[(9.3, 11.0)], halls=[(-1, 7.2), (11.45, 99)], zebra=[(11.45, 16.6)], branch=[dict(a=2.55, b=5.15, pts=[(94, -40, 3.6, 3.3)], side=0, tag='wall')], pts=[
    (0, 0, 0, 7.5), (45, 0, 0, 7.5), (88, -4, 0, 7), (112, -28, 0, 6.5), (108, -62, 3, 6.5), (80, -84, 8, 6.5), (44, -84, 12, 6.5), (14, -100, 12, 6.5), (-6, -132, 14, 7), (-44, -148, 16, 7), (-84, -136, 13, 7.5), (-116, -108, 6, 7), (-112, -72, 4, 6.5), (-82, -56, 3, 6.5), (-50, -60, 2, 6.5), (-34, -38, 1, 6.5), (-62, -22, 0, 6.5), (-96, -24, 0, 6.5), (-118, -2, 0, 7), (-98, 22, 0, 7), (-62, 18, 0, 7.5), (-30, 4, 0, 7.5)],
    gap=[(9.72, 10.2)], glide=[(9.3, 11.2)], ramps=[(6.0, 0, 5, 4, .9), (18.9, -2.5, 3, 4, .8), (13.4, 2.0, 3, 4, .8)], pads=[(1.3, 2.5), (4.5, 0), (8.3, 0), (9.45, 0), (12.6, -1.5), (15.9, 0), (17.6, 2), (20.4, -2.5)], boxes=[2.1, 5.6, 8.0, 12.0, 14.6, 18.4, 21.2],
    hz=[('swing', 'h_chand', 3.4, 0, 1.2, 8.4, 4.6, 0, 1.), ('swing', 'h_chand', 16.8, 0, 1.2, 8.4, 4.6, 1.5, 1.), ('cross', 'h_eye', 6.6, 0, 1.1, 4.4, 4.0, 0, 1.), ('cross', 'h_eye', 14.0, 0, 1.1, 4.4, 4.4, 0, 1.), ('cross', 'h_eye', 14.3, 0, 1.1, 4.4, 4.4, 2.2, 1.), ('pop', 'h_arm', 20.0, -3.5, 1.1, 0, 3.8, 0, 1.), ('pop', 'h_arm', 20.12, 0.5, 1.1, 0, 3.8, 1.2, 1.), ('pop', 'h_arm', 20.24, 4.0, 1.1, 0, 3.8, 2.4, 1.), ('pop', 'h_arm', 8.7, 2.5, 1.1, 0, 4.2, .8, 1.), ('run', 'h_clock', 12.4, 2.6, .9, 60, 7.0, 0, 1.)])
# санные трассы «Новогоднего переполоха»: ice лёд, на нём скользко
T['frost'] = dict(name='Лесной склон', laps=3, side=3.0, bank=1.0, rail=1, ice=[(5.2, 7.5), (19.6, 21.0)], terrain=dict(hill=9.0, freq=.018, far=62), pts=[
    (0, 0, 10, 7), (45, 0, 10, 7), (88, -6, 9, 6.5), (116, -32, 7, 6.5), (104, -66, 4, 6.5), (66, -78, 2, 6.5), (30, -68, 1, 6.5), (0, -88, 0, 6.5), (-4, -124, 0, 6.5), (28, -148, 1, 6.5), (74, -142, 3, 6.5), (122, -132, 6, 6.5), (160, -100, 11, 6.5), (174, -56, 17, 6.5), (166, -8, 22, 6.5), (138, 36, 24, 7), (92, 54, 22, 7), (46, 48, 15, 7), (2, 60, 12.5, 7), (-44, 64, 11, 6.5), (-80, 38, 10.5, 6.5), (-72, 6, 10, 7), (-38, -1, 10, 7)],
    gap=[(16.42, 16.9)], glide=[(16.0, 17.7)], bridge=[(16.2, 17.1)], branch=[dict(a=10.2, b=13.6, pts=[(124, -98, 8, 3.4), (144, -62, 14, 3.4)], side=.6, tag='gully')],
    ramps=[(1.9, 3.2, 4, 4, .9), (3.6, 0, 5, 4, .9), (8.9, -2.5, 4, 4, .9), (18.6, 0, 5, 4, 1.0), (21.6, 3, 4, 4, .9)], pads=[(16.0, 0), (5.1, 2), (11.6, 0), (14.5, -2)], boxes=[2.6, 7.7, 12.6, 15.4, 19.2],
    hz=[('cross', 'h_snowb', 2.9, 0, 1.2, 4.6, 4.8, 0, 1.2), ('run', 'h_snowb', 14.0, 3.0, 1.1, 74, 6.4, 0, 1.1), ('run', 'h_snowb', 14.0, -3.0, 1.1, 74, 6.4, 3.2, 1.1), ('pop', 'h_sman', 9.7, -3, 1.2, 0, 4.2, 0, 1.), ('pop', 'h_sman', 9.85, 2.6, 1.2, 0, 4.2, 2.1, 1.), ('cross', 'h_snowb', 20.4, 0, 1.2, 4.4, 5.0, 1, 1.2)])
T['yule'] = dict(name='Праздничный город', laps=3, side=2.4, bank=.9, rail=1, ice=[(3.0, 5.4), (17.0, 18.9)], terrain=dict(hill=1.6, freq=.02, far=66), bridge=[(8.4, 11.6)], pts=[
    (0, 0, 0, 7.5), (46, 0, 0, 7.5), (90, 0, 0, 7), (120, -24, 0, 7), (122, -62, 0, 6.5), (96, -90, 0, 6.5), (56, -90, 1, 6.5), (24, -106, 3, 6.5), (-2, -140, 6, 6.5), (-42, -154, 9, 6.5), (-84, -140, 10, 6.5), (-104, -102, 8.5, 6.5), (-136, -74, 6, 6.5), (-152, -34, 4, 6.5), (-166, 6, 2.5, 6.5), (-152, 46, 1, 6.5), (-112, 62, .5, 6.5), (-78, 50, 0, 7), (-64, 22, 0, 7), (-38, 2, 0, 7.5)],
    branch=[dict(a=2.75, b=6.5, pts=[(92, -46, 0, 3.4), (68, -64, .4, 3.4)], side=0, tag='alley')], ramps=[(1.6, -3.4, 4, 4, .9), (7.3, 0, 5, 4, 1.0), (12.6, 0, 5, 4, .9), (15.6, 2.6, 4, 4, .9)], pads=[(6.7, 0), (10.6, 0), (13.6, -2), (19.2, 3)], boxes=[2.3, 5.9, 9.4, 13.1, 16.6],
    hz=[('swing', 'h_baub', 1.2, 0, 1.1, 8.4, 4.6, 0, 1.), ('swing', 'h_baub', 9.9, 0, 1.1, 8.4, 4.6, 0, 1.), ('swing', 'h_baub', 10.2, 0, 1.1, 8.4, 4.6, 1.5, 1.), ('pop', 'h_sman', 13.9, -3, 1.2, 0, 4.0, 0, 1.), ('pop', 'h_sman', 14.0, .4, 1.2, 0, 4.0, 1.3, 1.), ('pop', 'h_sman', 14.1, 3.6, 1.2, 0, 4.0, 2.6, 1.), ('cross', 'h_snowb', 17.8, 0, 1.2, 4.8, 4.8, 0, 1.2)])
T['glacier'] = dict(name='Сердце ледника', laps=2, side=2.0, bank=1.1, rail=1, ice=[(3.4, 6.4), (11.5, 13.2), (16.4, 18.0)], terrain=dict(hill=13.0, freq=.016, far=60), pts=[
    (0, 0, 20, 7), (46, 0, 20, 7), (92, 4, 19, 7), (130, -16, 16, 6.5), (136, -56, 11, 6.5), (104, -84, 7, 6.5), (62, -80, 4, 6.5), (28, -98, 2, 6.5), (20, -136, 1, 6.5), (50, -166, 2, 6.5), (96, -164, 6, 6.5), (140, -176, 11, 6.5), (164, -212, 16, 6.5), (138, -248, 20, 6.5), (92, -256, 23, 6.5), (46, -242, 25.5, 6.5), (2, -228, 27.5, 6.5), (-42, -206, 29, 6.5), (-70, -168, 30, 6.5), (-62, -124, 29, 6.5), (-86, -86, 27, 7), (-122, -58, 21, 7), (-132, -18, 20, 7), (-102, 8, 20, 7), (-58, 8, 20, 7), (-26, 2, 20, 7)],
    gap=[(20.45, 20.95)], glide=[(20.0, 21.9)], bridge=[(13.6, 15.4), (20.2, 21.2)], branch=[dict(a=6.3, b=9.8, pts=[(66, -108, 3.2, 3.4), (74, -138, 3.4, 3.4)], side=.5, tag='cave')],
    ramps=[(1.8, 0, 5, 4, 1.0), (7.6, -2.6, 4, 4, .9), (10.7, 0, 5, 4, .9), (16.0, 2.8, 4, 4, .9), (23.6, 0, 5, 4, 1.0)], pads=[(3.2, 0), (12.0, 2), (14.6, 0), (20.0, 0), (22.6, -2)], boxes=[2.6, 6.0, 11.0, 15.8, 19.3, 24.2],
    hz=[('fall', 'h_icic', 4.4, 0, 1.3, 4.6, 4.0, 0, .9), ('fall', 'h_icic', 4.8, 0, 1.3, 4.6, 4.0, 2, .9), ('cross', 'h_snowb', 8.6, 0, 1.2, 4.6, 4.6, 0, 1.2), ('pop', 'h_spike', 12.6, -3, 1.2, 0, 3.8, 0, 1.), ('pop', 'h_spike', 12.75, .4, 1.2, 0, 3.8, 1.2, 1.), ('pop', 'h_spike', 12.9, 3.6, 1.2, 0, 3.8, 2.4, 1.), ('fall', 'h_icic', 17.2, 0, 1.3, 4.6, 3.8, 0, .9), ('fall', 'h_icic', 17.6, 0, 1.3, 4.6, 3.8, 1.9, .9), ('run', 'h_snowb', 22.0, 0, 1.1, 60, 6.0, 0, 1.1)])
def ins(n, after, pts, swap={}, **add):   # новый участок посередине трассы: старые места сдвигаются сами
    D = T[n]; c = len(pts); f = lambda u: u + c if u > after + .5 else u; P = list(D['pts']); [P.__setitem__(k, v) for k, v in swap.items()]; D['pts'] = P[:after + 1] + pts + P[after + 1:]; D['sh'] = f
    for k in ('gap', 'glide', 'deck', 'bridge', 'bare', 'zebra', 'halls'):
        if k in D: D[k] = [(f(a), f(b)) for a, b in D[k]]   # пустых не заводить: само наличие halls строит коридор
    for b in D.get('branch', []): b['a'], b['b'] = f(b['a']), f(b['b'])
    for k in ('ramps', 'pads'): D[k] = [(f(q[0]), *q[1:]) for q in D[k]]
    D['boxes'] = [f(u) for u in D['boxes']]; D['hz'] = [(q[0], q[1], f(q[2]), *q[3:]) for q in D['hz']]
    for k, v in add.items(): D[k] = (sorted(D[k] + v) if k == 'boxes' else D.get(k, []) + v) if isinstance(v, list) else v
ins('grave', 13, [(-112, -106, 1, 6.5), (-152, -106, 1.5, 6.5), (-192, -104, 2, 6.5), (-222, -86, 5, 6.5), (-230, -52, 9, 6.5), (-208, -24, 11, 6.5), (-172, -28, 7, 6.5), (-140, -52, 2.5, 6.5)], {14: (-114, -68, 1, 6)}, zones=[('field', 10.5, 13.4), ('nave', 13.4, 16.3), ('via', 17.0, 20.4)], bridge=[(17.2, 20.0)], ramps=[(20.9, 0, 5, 4, .9)], pads=[(14.2, 0), (18.6, 2)], boxes=[16.6], hz=[('swing', 'h_bell', 14.7, 0, 1.4, 8.4, 4.4, 0, 1.), ('swing', 'h_bell', 15.35, 0, 1.4, 8.4, 4.4, 1.5, 1.)])
ins('swamp', 16, [(108, 6, .6, 6), (142, 30, 1, 6), (150, 66, 2, 6), (126, 96, 4, 6), (88, 106, 5.5, 6), (50, 102, 4, 6), (26, 90, 2, 6)], {16: (76, -14, .4, 5.5), 17: (8, 74, .8, 6), 18: (-5, 52, .3, 6.5), 19: (-2, 26, 0, 6.5)}, deck=[(17.0, 19.2)], zones=[('log', 20.0, 22.4)], ramps=[(22.6, 0, 5, 4, .9)], pads=[(19.7, 0), (21.2, 0)], boxes=[18.4], hz=[('pop', 'h_tent', 17.8, -2.4, 1.1, 0, 4.2, 0, 1.), ('pop', 'h_tent', 18.0, 2.4, 1.1, 0, 4.2, 2.1, 1.), ('swing', 'h_log', 21.6, 0, 1.0, 8.4, 4.4, .8, 1.)])
ins('carnival', 17, [(-104, -62, 1, 6.5), (-142, -66, 5, 6.5), (-182, -60, 16, 6.5), (-212, -36, 20, 6.5), (-210, -2, 12, 6.5), (-186, 24, 9, 6.5), (-156, 36, 15, 6.5), (-126, 32, 8, 6.5)], {18: (-100, 20, 3, 6.5), 19: (-74, 9, .5, 7), 20: (-50, 2, 0, 7.5), 21: (-26, 0, 0, 7.5)}, bridge=[(18.5, 26.3)], zones=[('coaster', 18.4, 26.4)], ramps=[(24.1, 0, 5, 4, .9)], pads=[(19.1, 0), (21.6, 0), (23.2, 0)], boxes=[20.9], hz=[('cross', 'h_ball', 22.6, 0, 1.0, 4.8, 4.0, 1, 1.)])
ins('moon', 12, [(-180, -18, 41, 7), (-216, -22, 42, 7), (-244, -50, 44, 7), (-250, -90, 47, 7), (-278, -120, 50, 7), (-314, -110, 49, 7), (-326, -72, 47, 7), (-314, -34, 44.5, 7), (-286, -4, 42.5, 7), (-248, 16, 41, 7), (-206, 22, 40, 7), (-164, 12, 39.5, 6.5)], {}, laps=2, zones=[('geode', 14.6, 17.3), ('clock', 18.8, 21.6)], ramps=[(18.2, 0, 5, 4, .9)], pads=[(14.4, 0), (21.8, 0)], boxes=[17.6, 23.2], hz=[('swing', 'h_pend', 19.6, 0, 1.1, 8.4, 4.8, 0, 1.), ('swing', 'h_pend', 20.2, 0, 1.1, 8.4, 4.8, 1.6, 1.), ('fall', 'p_star', 22.6, 0, 1.3, 5, 3.8, 0, 1.)])
ins('mad', 17, [(-136, -26, 1, 6.5), (-176, -22, 3, 6.5), (-208, 2, 5, 6.5), (-212, 40, 7, 6.5), (-184, 64, 7, 6.5), (-146, 62, 5, 6.5), (-114, 44, 3, 6.5)], {18: (-88, 30, 1.5, 7), 19: (-64, 20, .5, 7), 20: (-46, 10, 0, 7.5), 21: (-26, 3, 0, 7.5)}, zones=[('lib', 17.6, 24.4)], ramps=[(21.6, 0, 5, 4, .9)], pads=[(19.4, 0), (23.2, 0)], boxes=[20.6], hz=[('swing', 'h_chand', 18.9, 0, 1.2, 8.4, 4.6, .8, 1.), ('pop', 'h_arm', 22.4, -2.5, 1.1, 0, 3.8, 0, 1.), ('pop', 'h_arm', 22.55, 2.5, 1.1, 0, 3.8, 1.9, 1.)])
def spline(P, closed, n=60):   # центростремительный Кэтмелл-Ром по всем столбцам
    P = np.array(P, float); m = len(P); out = []; own = []
    Q = lambda i: P[i % m] if closed else P[min(max(i, 0), m - 1)] + (0 if 0 <= i < m else (P[0] - P[1] if i < 0 else P[-1] - P[-2]))
    for i in range(m if closed else m - 1):
        p = [Q(i + k) for k in (-1, 0, 1, 2)]; t = [0]
        for a, b in zip(p[:-1], p[1:]): t.append(t[-1] + max(np.linalg.norm((b - a)[:3]), 1e-6) ** .5)
        u = np.linspace(t[1], t[2], n, endpoint=False)[:, None]; L = lambda a, b, ta, tb: (tb - u) / (tb - ta) * a + (u - ta) / (tb - ta) * b
        A = [L(p[k], p[k + 1], t[k], t[k + 1]) for k in range(3)]; B = [L(A[0], A[1], t[0], t[2]), L(A[1], A[2], t[1], t[3])]; out.append(L(B[0], B[1], t[1], t[2])); own.append(i + np.arange(n) / n)
    if not closed: out.append(P[-1:]); own.append([m - 1.])
    return np.concatenate(out), np.concatenate(own)
def smooth(x, k, closed):
    w = np.hanning(2 * k + 3)[1:-1]; w /= w.sum(); q = np.concatenate([x[-k:], x, x[:k]]) if closed else np.concatenate([np.repeat(x[:1], k, 0), x, np.repeat(x[-1:], k, 0)])
    return np.convolve(q, w, 'valid') if x.ndim == 1 else np.stack([np.convolve(q[:, i], w, 'valid') for i in range(x.shape[1])], 1)
class Path:
    def __init__(s, C, own, closed, side, bank):
        d = np.linalg.norm(np.diff(np.r_[C, C[:1]] if closed else C, axis=0)[:, :3], axis=1); L = np.r_[0, np.cumsum(d)]; s.L = L[-1]; n = int(round(s.L / STEP)); at = np.arange(n + (not closed)) * s.L / n; X = np.r_[C, C[:1]] if closed else C; o = np.r_[own, own[-1] + (own[1] - own[0])] if closed else own
        F = np.stack([np.interp(at, L, X[:, i]) for i in range(X.shape[1])], 1); s.u = np.interp(at, L, o); s.n = len(F); s.closed = closed; s.ds = s.L / n; F[:, :3] = smooth(F[:, :3], 3, closed) if closed else F[:, :3]; s.P = F[:, :3]; s.hw = F[:, 3]
        g = lambda x: (np.roll(x, -1, 0) - np.roll(x, 1, 0)) / (2 * s.ds) if closed else np.gradient(x, s.ds, axis=0)
        t = g(s.P); s.T = t / np.linalg.norm(t, axis=1, keepdims=True); h = np.unwrap(np.arctan2(s.T[:, 0], -s.T[:, 2])) if not closed else None
        a = np.arctan2(s.T[:, 0], -s.T[:, 2]); da = (np.roll(a, -1) - np.roll(a, 1) + pi) % (2 * pi) - pi; s.k = smooth(da / (2 * s.ds), 4, closed)   # кривизна, + вправо
        if not closed: s.k[:3] = s.k[-3:] = 0
        s.b = smooth(np.clip(s.k * 7 * bank, -.30, .30), 8, closed)
        if not closed: s.b *= np.clip(np.minimum(np.arange(s.n), np.arange(s.n)[::-1]) / 8, 0, 1)
        up = np.array([0, 1., 0]); r = np.cross(s.T, up); r /= np.linalg.norm(r, axis=1, keepdims=True); u = np.cross(r, s.T); s.R = r * np.cos(s.b)[:, None] - u * np.sin(s.b)[:, None]; s.U = np.cross(s.R, s.T)
        rad = 1 / np.maximum(np.abs(s.k), 1e-4); s.w = [None, None]
        for q, sg in ((0, -1), (1, 1)): lim = np.where(np.sign(s.k) == sg, rad - 2.0, 99); s.w[q] = smooth(np.clip(np.minimum(s.hw + side, lim), s.hw, None), 4, closed); s.w[q] = np.maximum(s.w[q], s.hw)
    def at(s, u): return int(np.argmin(np.abs(s.u - u)))
    def mask(s, rs): m = np.zeros(s.n, bool); [m.__ior__((s.u >= a) & (s.u <= b)) for a, b in rs]; return m
class Mesh:
    def __init__(s): s.p = {}
    def add(s, mat, V, UV, F, N=None):   # F: треугольники, лицо по правилу правой руки
        V, UV, F = np.asarray(V, float).reshape(-1, 3), np.asarray(UV, float).reshape(-1, 2), np.asarray(F, int).reshape(-1, 3)
        if N is None: fn = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); N = np.zeros_like(V); [np.add.at(N, F[:, i], fn) for i in range(3)]; N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9
        q = s.p.setdefault(mat, [[], [], [], [], 0]); q[0].append(V); q[1].append(N); q[2].append(UV); q[3].append(F + q[4]); q[4] += len(V)
    def strip(s, mat, A, UV, closed, skip=None, flip=False):   # A[n, k, 3]: ряды точек поперёк
        n, k = A.shape[:2]; f = []
        if closed: A = np.r_[A, A[:1]]; e = UV[-1:] * [1, 1]; e[..., 1] += UV[1, 0, 1] - UV[0, 0, 1]; UV = np.r_[UV, e]
        for i in range(n if closed else n - 1):
            if skip is not None and (skip[i] or skip[(i + 1) % n]): continue
            for j in range(k - 1): a, b, c, d = i * k + j, i * k + j + 1, (i + 1) * k + j + 1, (i + 1) * k + j; f += [(a, b, c), (a, c, d)] if not flip else [(a, c, b), (a, d, c)]
        if f: s.add(mat, A, UV, f)
    def write(s, name):
        with open(f'{HERE}/{name}.bin', 'wb') as f:
            f.write(struct.pack('<i', len(s.p))); tr = 0
            for m, (V, N, U, F, _) in s.p.items():
                V, N, U, F = (np.concatenate(x) for x in (V, N, U, F)); K = np.unique(F); mp = np.full(len(V), -1); mp[K] = np.arange(len(K)); V, N, U, F = V[K], N[K], U[K], mp[F][:, ::-1]; tr += len(F); f.write(struct.pack('<48sii', f't|{m}'.encode(), len(V), len(F))); z = np.zeros((len(V), 2), '<f4')
                for x in (V, N, U): f.write(np.ascontiguousarray(x).astype('<f4').tobytes())
                f.write(z.tobytes()); f.write(np.zeros((len(V), 4), '<f2').tobytes()); f.write(np.zeros((len(V), 4), '<f2').tobytes()); f.write(np.ascontiguousarray(F).astype('<i4').tobytes())
            print(name, 'треугольников', tr)
def noise(x, z, f, seed):   # гладкий шум суммой волн
    r = np.random.default_rng(seed); h = 0
    for i in range(7): a = r.uniform(0, 2 * pi); q = f * 1.35 ** i; h = h + np.sin((x * np.cos(a) + z * np.sin(a)) * q * 2 + r.uniform(0, 6)) / (1 + i * .7)
    return h / 2.6
def scatter(tr, near, items, seed=3):
    r = np.random.default_rng(seed); out = {}; used = []; box = tr['box']
    for m, cnt, d0, d1, s0, s1, rad, *opt in items:
        k = 0; L = out.setdefault(m, [])
        for _ in range(cnt * 40):
            if k >= cnt: break
            x, z = r.uniform(box[0], box[1]), r.uniform(box[2], box[3]); s = r.uniform(s0, s1); d, _, face = near(x, z)
            if d < d0 + rad * s or d > d1 or any((x - a) ** 2 + (z - b) ** 2 < (rad * s + c) ** 2 * .7 for a, b, c in used): continue
            y = tr['ground'](x, z)
            if y is None or ('dry' in opt and y < tr.get('water', -99) + .1) or ('wet' in opt and y > tr['water'] - .1): continue
            used.append((x, z, rad * s)); L.append([round(x, 2), round((tr['water'] if 'wet' in opt else y) - .05, 2), round(z, 2), round(face if 'face' in opt else r.uniform(0, 2 * pi), 2), round(s, 2)]); k += 1
    return out
TABLE = [(-38, -96), (18, -96), (22, -85), (84, -85), (88, -96), (140, -96), (150, -86), (150, 46), (140, 56), (-68, 56), (-78, 46), (-78, -12), (-68, -22), (-38, -28)]; COUNTER = [(-190, -96), (-62, -96), (-56, -90), (-56, -34), (-62, -28), (-88, -24), (-94, -18), (-94, 6), (-100, 12), (-190, 12)]; ROOM = (-190, 230, -200, 150, 125); DOORS = [(88, -.25, 13.4, 14), (15.5, 55, 13.4, 14)]   # проёмы в стене x=230: где, низ, полуширина, прямая часть
def inside_(P, x, z): c = False; [c := c != (((a[1] > z) != (b[1] > z)) and x < (b[0] - a[0]) * (z - a[1]) / (b[1] - a[1]) + a[0]) for a, b in zip(P, P[1:] + P[:1])]; return c
FLOOR = lambda x, z: 12.75 if inside_(COUNTER, x, z) else -.25
def kitchen(M):   # комната великана: стол, стойка, пол, стены
    import mathutils_tri as mt
    for m, P, y, th in (('table', TABLE, 25.75, 1.6), ('counter', COUNTER, 12.75, 13.)):
        V = [(x, y, z) for x, z in P]; M.add(m, V, [(x / 4, z / 4) for x, z in P], mt.ears(P)); n = len(P); L = 0
        prof = [(0, 0), (.5, -.25), (.7, -.8), (.4, -th)] if m == 'table' else [(0, 0), (1.0, -.1), (1.2, -.8), (.9, -1.5), (0, -1.5), (0, -th)]; c = np.array(P, float); d = np.roll(c, -1, 0) - c; d /= np.linalg.norm(d, axis=1, keepdims=True); nr = np.stack([d[:, 1], -d[:, 0]], 1); nr = nr if mt.area(P) > 0 else -nr; mi = nr + np.roll(nr, 1, 0); mi /= (mi * nr).sum(1, keepdims=True); R_ = np.stack([np.stack([c[:, 0] + mi[:, 0] * o, np.full(n, y + h), c[:, 1] + mi[:, 1] * o], 1) for o, h in prof]); ln = np.r_[0, np.cumsum(np.linalg.norm(np.roll(c, -1, 0) - c, axis=1))]
        for i in range(n):
            j = (i + 1) % n; a = np.stack([R_[:, i], R_[:, j]], 1); M.strip(m + '_side', a, np.stack([np.stack([np.full(len(prof), q / 4), [h / 4 for _, h in prof]], 1) for q in (ln[i], ln[i + 1])], 1), False, flip=mt.area(P) < 0)
    x0, x1, z0, z1, h = ROOM; qd = lambda m, P, U: M.add(m, P, U, [(0, 1, 2), (0, 2, 3)]); M.add('floor', [(x0, -.25, z0), (x1 + 8, -.25, z0), (x1 + 8, -.25, z1), (x0, -.25, z1)], [(x0 / 4, z0 / 4), (x1 / 4, z0 / 4), (x1 / 4, z1 / 4), (x0 / 4, z1 / 4)], [(0, 2, 1), (0, 3, 2)])
    qd('beams', [(x0, h, z0), (x1, h, z0), (x1, h, z1), (x0, h, z1)], [(0, 0), (90, 0), (90, 70), (0, 70)])
    for a, b in (((x0, z0), (x1, z0)), ((x1, z1), (x0, z1)), ((x0, z1), (x0, z0))): l = abs(a[0] - b[0]) + abs(a[1] - b[1]); qd('wall', [(a[0], -.25, a[1]), (b[0], -.25, b[1]), (b[0], h, b[1]), (a[0], h, a[1])], [(0, 0), (l / 4, 0), (l / 4, h / 4), (0, h / 4)])
    xo = x1 + 8.; ho = h + 14   # восточная стена с двумя проёмами: внутри, снаружи и откосы
    for m, X_, top, side in (('wall', x1, h, 1), ('keep', xo, ho, -1)):
        zs = sorted({z0 - 8 if side < 0 else z0, z1 + 8 if side < 0 else z1} | {c + w * k for c, _, w, _ in DOORS for k in np.linspace(-1, 1, 21)})
        for a, b in zip(zs, zs[1:]):
            c_ = (a + b) / 2; hol = sorted([(y_, [y_ + s_ + np.sqrt(max(0, w * w - (q - c) ** 2)) for q in (a, b)]) for c, y_, w, s_ in DOORS if abs(c_ - c) < w], key=lambda q: q[0]); lo = [-.25, -.25]
            for y_, tp in hol + [(top, None)]:
                hi = [y_, y_]
                if hi[0] - lo[0] > .01 or hi[1] - lo[1] > .01: P_ = [(X_, lo[0], a), (X_, lo[1], b), (X_, hi[1], b), (X_, hi[0], a)]; U_ = [(p_[2] / 4, p_[1] / 4) for p_ in P_]; M.add(m, P_, U_, [(0, 1, 2), (0, 2, 3)] if side > 0 else [(0, 2, 1), (0, 3, 2)])
                lo = tp or lo
    for c, y_, w, s_ in DOORS:
        Q = [(c - w, y_)] + [(c - w * np.cos(t), y_ + s_ + w * np.sin(t)) for t in np.linspace(0, pi, 17)] + [(c + w, y_)]; ln = 0
        for a, b in zip(Q, Q[1:]): l = np.hypot(b[0] - a[0], b[1] - a[1]); qd('wall', [(x1, a[1], a[0]), (x1, b[1], b[0]), (xo, b[1], b[0]), (xo, a[1], a[0])], [(0, ln / 4), (0, (ln + l) / 4), (2, (ln + l) / 4), (2, ln / 4)]); ln += l
        if y_ > 1: qd('wall', [(x1, y_, c + w), (x1, y_, c - w), (xo, y_, c - w), (xo, y_, c + w)], [(0, 0), (0, 6), (2, 6), (2, 0)])
    for a, b in (((x0 - 8, z0 - 8), (xo, z0 - 8)), ((xo, z1 + 8), (x0 - 8, z1 + 8))): l = abs(a[0] - b[0]); M.add('keep', [(a[0], -.25, a[1]), (b[0], -.25, b[1]), (b[0], ho, b[1]), (a[0], ho, a[1])], [(0, 0), (l / 4, 0), (l / 4, ho / 4), (0, ho / 4)], [(0, 2, 1), (0, 3, 2)])
    zm = (z0 + z1) / 2; e0, e1 = z0 - 14, z1 + 14; ry = ho + 90   # двускатная крыша
    for z_, sg in ((e0, 1), (e1, -1)): M.add('roof', [(x0 - 14, ho - 3, z_), (xo + 6, ho - 3, z_), (xo + 6, ry, zm), (x0 - 14, ry, zm)], [(0, 0), (112, 0), (112, 50), (0, 50)], [(0, 1, 2), (0, 2, 3)][::1] if sg < 0 else [(0, 2, 1), (0, 3, 2)])
    M.add('keep', [(xo, ho - .5, z0 - 8), (xo, ho - .5, z1 + 8), (xo, ry - 3, zm)], [(0, 0), (90, 0), (45, 24)], [(0, 2, 1)])
STALK = (312., 62.)
def yard(M, main):   # двор: луг с холмами до горизонта и бобовый стебель
    lo = main.P[main.P[:, 1] < 6]; lo = lo[lo[:, 0] > 225]; gx = np.arange(239., 760, 9); gz = np.arange(-420., 520, 9); X_, Z_ = np.meshgrid(gx, gz); d = np.hypot(X_[..., None] - lo[:, 0], Z_[..., None] - lo[:, 2]); j = d.argmin(-1); d = d.min(-1); far = np.clip((d - 12) / 60, 0, 1) ** 1.4; H = np.minimum(lo[j, 1], .1) - .35 + far * (6 * (noise(X_, Z_, .013, 5) + .5) + 34 * np.clip((d - 110) / 200, 0, 1) ** 1.5 * (.7 + .5 * noise(X_, Z_, .009, 8)))
    H = np.where(X_ < 250, np.minimum(H, -.3), H); M.yard = lambda x, z: float(H[min(len(gz) - 1, int(round((z + 420) / 9))), min(len(gx) - 1, int(round((x - 239) / 9)))]); nx, nz = len(gx), len(gz); i = np.arange(nx * nz).reshape(nz, nx); a, b, c, e = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, 1:].ravel(), i[1:, :-1].ravel(); M.add('land', np.stack([X_, H, Z_], -1), np.stack([X_, Z_], -1) / 4, np.r_[np.stack([a, e, c], 1), np.stack([a, c, b], 1)])
    cx, cz = STALK; ys = np.arange(-6, 205, 2.5); k = 13
    for v in range(4):   # четыре перевитых стебля
        rr = (3.9 if v < 3 else 2.2) * np.interp(ys, [-6, 0, 20, 205], [1.9, 1.5, 1.0, .75]); tw = ys * (.045 if v < 3 else -.085) + v * 2.094; R_ = np.interp(ys, [-6, 0, 20, 205], [7.5, 5.6, 3.9, 2.6]) if v < 3 else np.interp(ys, [-6, 20, 205], [11, 7.2, 5.]); C_ = np.stack([cx + R_ * np.cos(tw), ys, cz + R_ * np.sin(tw)], 1); A_ = np.arange(k) / (k - 1) * 2 * pi
        M.strip('stalk', np.stack([C_ + rr[:, None] * np.stack([np.full(len(ys), np.cos(q)), np.zeros(len(ys)), np.full(len(ys), np.sin(q))], 1) for q in A_], 1), np.stack([np.stack([np.full(len(ys), q / (2 * pi) * 4), ys / 5 + np.full(len(ys), q * .3)], 1) for q in A_], 1), False, flip=False)
    M.brace = []; last = -99
    for i in range(main.n):   # побеги держат дорогу снизу
        if not (21.9 < main.u[i] < 31.6) or i * main.ds - last < 13: continue
        last = i * main.ds; p = main.P[i]; d_ = np.array((p[0] - cx, 0, p[2] - cz)); l = np.linalg.norm(d_); d_ /= l; t = np.linspace(0, 1, 9); r_ = 3 + t * (l + 6.6 - 3); y_ = p[1] - 1.9 - 9 * (1 - t) ** 2.2; w_ = 1.5 - .95 * t; C_ = np.stack([cx + d_[0] * r_, y_, cz + d_[2] * r_], 1); s_ = np.array((-d_[2], 0, d_[0])); A_ = np.arange(9) / 8 * 2 * pi
        M.strip('stalk', np.stack([C_ + w_[:, None] * (np.cos(q) * s_ + np.sin(q) * np.array((0, 1., 0))) for q in A_], 1), np.stack([np.stack([np.full(9, q / 3), r_ / 5], 1) for q in A_], 1), False, flip=True); M.brace.append((*(C_[8] + d_ * .8), 0))
def beam_(M, m, a, b, w):   # брус между двумя точками
    a, b = np.array(a, float), np.array(b, float); d = b - a; l = np.linalg.norm(d); d /= l; s_ = np.cross(d, [0, 0, 1.] if abs(d[2]) < .8 else [1., 0, 0]); s_ /= np.linalg.norm(s_); t_ = np.cross(d, s_); C_ = [(1, 1), (-1, 1), (-1, -1), (1, -1), (1, 1)]
    for (p, q), (r_, o_) in zip(C_, C_[1:]): f = lambda x, y: (s_ * x + t_ * y) * w; M.add(m, [a + f(p, q), a + f(r_, o_), b + f(r_, o_), b + f(p, q)], [(0, 0), (w * 2, 0), (w * 2, l), (0, l)], [(0, 1, 2), (0, 2, 3)])
def trestle(M, main, tr):   # деревянные леса под горками: стойки, пояса и косынки до земли
    k_ = [i for i in range(0, main.n, 4) if main.br[i] and main.u[i] > 17]; prev = None
    for i in k_:
        p = main.P[i]; w = main.hw[i]; top = [p + main.R[i] * s_ * (w * .82) - (0, 1.3, 0) for s_ in (-1, 1)]; q = np.concatenate([main.P[(np.abs(np.arange(main.n) - i) > 30)]]); g_ = [tr['ground'](t[0], t[2]) - .4 for t in top]; h = min(top[0][1] - g_[0], top[1][1] - g_[1])
        if h < 1.2 or np.hypot(q[:, 0] - p[0], q[:, 2] - p[2]).min() < 9: prev = None; continue
        [beam_(M, 'trest', (t[0] + (t[0] - p[0]) * .012 * h, g, t[2] + (t[2] - p[2]) * .012 * h), t, .26) for t, g in zip(top, g_)]; lv = np.arange(top[0][1], max(g_) + 1.4, -4.4)
        for y in lv: a, b = [np.array((t[0], y - (top[0][1] - t[1]), t[2])) for t in top]; beam_(M, 'trest2', a, b, .17)
        for y in lv[:-1]: beam_(M, 'trest2', (top[0][0], y, top[0][2]), (top[1][0], y - 4.4, top[1][2]), .12); beam_(M, 'trest2', (top[1][0], y, top[1][2]), (top[0][0], y - 4.4, top[0][2]), .12)
        if prev is not None and i - prev[0] < 6: [beam_(M, 'trest2', prev[1][s_], (top[s_][0], max(g_[s_], top[s_][1] - 5.), top[s_][2]), .12) for s_ in (0, 1)]
        prev = (i, top)
def make(n):
    D = T[n]; C, own = spline(np.array(D['pts'], float)[:, [0, 2, 1, 3]], True); main = Path(C, own, True, D['side'], D['bank']); paths = [main]; meta = []
    if n == 'kitchen':   # наклонное полотно не должно уходить под стол, стойку и пол
        need = np.zeros(main.n)
        for i in range(main.n):
            for sg in np.linspace(-1, 1, 7):
                q = main.P[i] + main.R[i] * sg * (np.maximum(*main.w)[i] + .3)
                for P_, y_ in ((TABLE, 25.75), (COUNTER, 12.75), (None, -.25)):
                    if (P_ is None or inside_(P_, q[0], q[2])) and abs(main.P[i, 1] - y_) < 2.2: need[i] = max(need[i], y_ + .10 - q[1])
        r_ = 6; top = np.stack([np.roll(need, k) for k in range(-r_, r_ + 1)]).max(0); lift = np.stack([np.roll(top, k) for k in range(-r_, r_ + 1)]).mean(0); main.P[:, 1] += lift; print(f'kitchen: поднято до {lift.max():.2f} м')
    for b in D.get('branch', []):
        ia, ib = main.at(b['a']), main.at(b['b']); k = 9
        P0, P1 = main.P[ia], main.P[ib]; e0, e1 = main.P[ia] + main.T[ia] * k, main.P[ib] - main.T[ib] * k; w = b['pts'][0][3] * 1.75
        q = np.array(b['pts'], float)[:, [0, 2, 1, 3]]; Cb, ob = spline(np.r_[[[*P0, w]], [[*e0, w]], q, [[*e1, w]], [[*P1, w]]], False); p = Path(Cb, ob, False, b.get('side', 0), D['bank']); p.b *= 0; paths.append(p); meta.append((ia, ib, b))
    for p in paths[1:]:   # у развилки полотно лежит на высоте главного
        for i in range(p.n):
            j = int(np.argmin(((main.P - p.P[i])[:, [0, 2]] ** 2).sum(1))); dd = np.linalg.norm((main.P[j] - p.P[i])[[0, 2]]); w = np.clip((main.hw[j] + 6 - dd) / 6, 0, 1); x = (p.P[i] - main.P[j]) @ np.cross(main.T[j], [0, 1, 0]); p.P[i, 1] = p.P[i, 1] * (1 - w) + (main.P[j, 1] - np.sin(main.b[j]) * x) * w - .02 * (w > 0)
            if 'halls' not in D: w2 = np.clip((np.maximum(*main.w)[j] + 7 - dd) / 6, 0, 1); um = main.U[j]; r_ = p.R[i].copy(); r_[1] = r_[1] * (1 - w2) - (r_[0] * um[0] + r_[2] * um[2]) / um[1] * w2; r_ /= np.linalg.norm(r_); p.R[i] = r_; u_ = np.cross(p.T[i], r_); p.U[i] = u_ / np.linalg.norm(u_) * np.sign(u_[1])   # и с тем же наклоном
    M = Mesh(); J = []; gaps = main.mask(D.get('gap', [])); glide = main.mask(D.get('glide', [])); deck = main.mask(D.get('deck', [])); bridge = main.mask(D.get('bridge', [])) | gaps
    for pi_, p in enumerate(paths):
        ow = [p.w[0].copy(), p.w[1].copy()]; dk = deck if pi_ == 0 else np.full(p.n, bool(meta[pi_ - 1][2].get('deck'))); br = bridge if pi_ == 0 else np.zeros(p.n, bool); gp = gaps if pi_ == 0 else np.zeros(p.n, bool)
        flat = smooth((dk | br).astype(float), 3, p.closed)
        for q in (0, 1): ow[q] = p.hw + (ow[q] - p.hw) * (1 - np.clip(flat * 1.5, 0, 1))
        opn = [np.zeros(p.n, bool), np.zeros(p.n, bool)]; inside = np.zeros(p.n, bool)
        for o in paths:
            if o is p: continue
            for i in range(p.n):
                for q, sg in ((0, -1), (1, 1)):
                    e = p.P[i] + p.R[i] * sg * ow[q][i]; j = int(np.argmin(((o.P - e) ** 2).sum(1))); v = e - o.P[j]
                    if abs(v[1]) < 2 and abs(v @ o.R[j]) < ((o.hw[j] - .2 if pi_ == 0 else o.hw[j] + .9) if 'halls' in D else (o.hw[j] + 1.5 if pi_ == 0 else max(o.w[0][j], o.w[1][j]) + .5)) and abs(v @ o.T[j]) < 3: opn[q][i] = True
                if pi_: j = int(np.argmin(((o.P - p.P[i]) ** 2).sum(1))); inside[i] |= np.linalg.norm(p.P[i] - o.P[j]) < o.hw[j] - p.hw[i] + .3
        for q in (0, 1): opn[q] = np.convolve(np.r_[opn[q][-2:], opn[q], opn[q][:2]] if p.closed else np.pad(opn[q], 2), np.ones(5), 'valid') > (2 if 'halls' in D else 0)
        if 'halls' in D and pi_ == 0: ow = [ow[q] + np.convolve(np.pad(opn[q].astype(float), 2, 'wrap'), np.ones(5) / 5, 'valid') * 1.6 for q in (0, 1)]; p.ow = ow; p.opn = opn   # у развилки пол шире, без щелей
        rl = np.full(p.n, bool(D['rail']) or (pi_ > 0 and not meta[pi_ - 1][2].get('bare'))) | (main.mask(D.get('railed', [])) if pi_ == 0 else False); rails = [rl & ~gp & ~opn[0], rl & ~gp & ~opn[1]]
        if pi_ == 0 and 'bare' in D: b_ = main.mask(D['bare']); rails = [x & ~b_ for x in rails]
        s = np.arange(p.n) * p.ds; up = p.U; pt = lambda x, h=0.: p.P + p.R * np.broadcast_to(x, p.n)[:, None] + up * np.broadcast_to(h, p.n)[:, None]; row = lambda xs, hs=None: np.stack([pt(x, 0 if hs is None else hs[i]) for i, x in enumerate(xs)], 1)
        xs = [p.hw * k for k in np.linspace(-1, 1, 9)]; uv = np.stack([np.stack([np.full(p.n, k), s], 1) for k in np.linspace(-1, 1, 9)], 1); M.strip('road_deck', row(xs), uv, p.closed, gp | ~dk) if pi_ == 0 else None; zb = main.mask(D.get('zebra', [])) if pi_ == 0 else np.zeros(p.n, bool); ic = main.mask(D.get('ice', [])) if pi_ == 0 else np.zeros(p.n, bool); zn = np.array([next((z_ for z_, a_, b_ in D.get('zones', []) + [('ice', *q_) for q_ in D.get('ice', [])] if a_ <= u_ < b_), '') if pi_ == 0 else '' for u_ in p.u])
        def strips(m_, A_, U_, no_, flip=False):   # каждый участок своим материалом
            for z_ in dict.fromkeys(zn.tolist()): M.strip(m_ + ('_' + z_ if z_ else ''), A_, U_, p.closed, no_ | ~((zn == z_) | (np.roll(zn, 1) == z_)), flip=flip)
        hl = main.mask(D.get('halls', [])) if pi_ == 0 else np.full(p.n, 'halls' in D)
        if zb.any(): M.strip('road_z', row(xs), uv, p.closed, gp | ~zb)
        if pi_:   # ветка не рисует пол там, где уже лежит главный, а рядом с ним ложится точно на его наклон
            A = row(xs)
            if 'halls' not in D:
                for k in range(9):
                    j_ = ((main.P[None][:, :, [0, 2]] - A[:, k][:, None][:, :, [0, 2]]) ** 2).sum(2).argmin(1); v_ = A[:, k] - main.P[j_]; rh = np.hypot(main.R[j_, 0], main.R[j_, 2]); la = (v_[:, 0] * main.R[j_, 0] + v_[:, 2] * main.R[j_, 2]) / rh; y_ = main.P[j_, 1] + la * main.R[j_, 1] / rh + np.where(np.abs(la) > main.hw[j_], .05, -.05)
                    w_ = np.clip((np.maximum(*main.ow)[j_] + 5 - np.hypot(v_[:, 0], v_[:, 2])) / 5, 0, 1) * (np.abs(v_[:, 1]) < 3); A[:, k, 1] = A[:, k, 1] * (1 - w_) + y_ * w_
            jc_ = ((main.P[None] - p.P[:, None]) ** 2).sum(2).argmin(1); lc_ = ((p.P - main.P[jc_]) * main.R[jc_]).sum(1); h_ = p.n // 2; g_ = np.nonzero(abs(lc_) > 2)[0]; sd_ = np.where(np.arange(p.n) < h_, np.sign(lc_[g_[0]]), np.sign(lc_[g_[-1]]))   # с какой стороны ветка: на другой стороне главной дороги её полотна нет
            for k in range(8):
                c_ = (A[:, k] + A[:, k + 1]) / 2; j_ = ((main.P[None] - c_[:, None]) ** 2).sum(2).argmin(1); v_ = c_ - main.P[j_]; in_ = (abs((v_ * main.R[j_]).sum(1)) < main.hw[j_] - (.1 if 'halls' in D else 1.3)) & (abs(v_[:, 1]) < 1.6); in_ |= ('halls' not in D) & ((v_ * main.R[j_]).sum(1) * sd_ < 0) & (abs((v_ * main.R[j_]).sum(1)) < np.maximum(*main.ow)[j_] + 2) & (abs(v_[:, 1]) < 1.6); [M.strip(m_, A[:, k:k + 2], uv[:, k:k + 2], p.closed, in_ | o_) for m_, o_ in (('road', dk), ('road_deck', ~dk)) if (~o_).any()]
        else: strips('road', row(xs), uv, gp | (zb & np.roll(zb, 1) & np.roll(zb, -1)) | (dk & np.roll(dk, 1) & np.roll(dk, -1)) | (inside & np.roll(inside, 1) & np.roll(inside, -1)))
        for q, sg in ((0, -1), (1, 1)):   # обочина, бордюр, торец моста
            f = [p.hw, p.hw + (ow[q] - p.hw) * .5, ow[q]]; oq = opn[q] * (.45 if 'halls' in D else 0.); hs = [-.0, -.06 + .05 * np.sin(s * .7) - oq * .7, -.03 - oq]; A = row([sg * x for x in f], hs); no = gp | (ow[q] - p.hw < .15) | (inside if 'halls' in D else opn[q] if pi_ else False); U = np.stack([np.stack([x * sg / 4, s / 4], 1) for x in f], 1); strips('side', A, U, no, flip=sg < 0)
            c = [p.hw - .42, p.hw - .36, p.hw + .04, p.hw + .10]; A = row([sg * x for x in c], [0, .05, .05, -.02]); U = np.stack([np.stack([np.full(p.n, k / 3), s], 1) for k in range(4)], 1); strips('curb', A, U, gp | inside | opn[q], flip=sg < 0)
            hang = br | dk | (n in ('moon', 'kitchen')); e = ow[q]; th = np.where(br | (n == 'moon'), 1.0, .3); A = row([sg * e, sg * (e + .25), sg * (e + .25), sg * (e - .6)], [0, -.1, -th, -th - .5]); U = np.stack([np.stack([np.full(p.n, k), s / 2], 1) for k in (0, .15, .6, 1.)], 1); strips('edge', A, U, gp | ~hang | inside, flip=sg < 0)
            r = np.array([(0, -.3), (0, .55), (.10, .72), (.34, .72), (.42, .55), (.42, -.3)]); A = np.stack([pt(sg * (e + .1 + a), b) for a, b in r], 1); U = np.stack([np.stack([np.full(p.n, k), s], 1) for k in np.r_[0, np.cumsum(np.linalg.norm(np.diff(r, axis=0), axis=1))]], 1); strips('rail', A, U, ~rails[q] | (hl if 'halls' in D else False), flip=sg < 0)
        if 'halls' in D:   # коридор дома: панель, обои, карниз, потолок, снаружи доски; у провала стены обломаны
            rr = np.random.default_rng(4 + pi_); e0 = np.convolve(np.r_[hl, hl, hl].astype(float), np.ones(15) / 15, 'same')[p.n:2 * p.n]; H = np.where(e0 > .97, 1., np.clip((e0 - .45) * 1.7, .12, 1) * rr.uniform(.55, 1., p.n)) * (9.5 if pi_ == 0 else 6.5); inb = inside | np.roll(inside, 1) | np.roll(inside, -1); full = e0 > .97; lb = zn == 'lib'; zs = [('', ~zb & ~lb), ('_z', zb), ('_lib', lb)]
            for q, sg in ((0, -1), (1, 1)):
                e = ow[q] + .12; cut = ~hl | opn[q] | (inb if pi_ else False); k6 = np.linspace(0, 1, 7)
                for z_, zm in zs:
                    c2_ = cut | ~zm
                    if (~c2_).any():
                        M.strip('wall' + z_, np.stack([pt(sg * (e + .16), 2.2 + (H - 2.2).clip(0) * k) for k in k6], 1), np.stack([np.stack([s, 2.2 + (H - 2.2).clip(0) * k], 1) for k in k6], 1), p.closed, c2_, flip=sg < 0)
                        A = np.stack([pt(sg * (e + a_), np.minimum(b_, H)) for a_, b_ in ((-.06, -.05), (-.06, .30), (0, .36), (0, 1.95), (-.08, 2.0), (-.08, 2.14), (.17, 2.2))], 1); M.strip('panel' + z_, A, np.stack([np.stack([s / 1.6, np.full(p.n, b_ / 1.6)], 1) for b_ in (-.05, .3, .4, 1.95, 2.05, 2.15, 2.3)], 1), p.closed, c2_, flip=sg < 0)
                A = np.stack([pt(sg * (e + .16), H - .7), pt(sg * (e - .10), H - .6), pt(sg * (e - .16), H - .3), pt(sg * (e - .45), H - .12), pt(sg * (e - .5), H)], 1); M.strip('trim', A, np.stack([np.stack([s / 1.6, np.full(p.n, b_)], 1) for b_ in (0, .2, .4, .6, .7)], 1), p.closed, cut | ~full, flip=sg < 0)
                A = np.stack([pt(sg * (e + .16), H), pt(sg * (e + .55), H), pt(sg * (e + .55), -1.2)], 1); M.strip('edge', A, np.stack([np.stack([s / 2, np.full(p.n, b_)], 1) for b_ in (0, .3, 5.)], 1), p.closed, cut, flip=sg < 0)
            ks = np.linspace(-1, 1, 9); wd = lambda k: np.where(k < 0, k * (ow[0] + .3), k * (ow[1] + .3)); A = np.stack([pt(wd(k), H - .05 + .8 * (1 - k * k)) for k in ks], 1); M.strip('ceil', A, np.stack([np.stack([wd(k) / 3.4, s / 3.4], 1) for k in ks], 1), p.closed, ~full | (inb if pi_ else False), flip=True)
        hang = br | dk | (n in ('moon', 'kitchen')); A = np.stack([pt(-(ow[0] - .6), -1.5), pt(ow[1] - .6, -1.5)], 1); strips('edge', A, np.stack([np.stack([np.full(p.n, k), s / 2], 1) for k in (0., 4.)], 1), gp | ~hang | inside, flip=True)
        R3 = lambda a, k=3: np.round(np.asarray(a, float), k).ravel().tolist(); f = gp * 1 + (glide if pi_ == 0 else 0) * 2 + dk * 4 + br * 8 + ic * 16
        J.append(dict(n=p.n, ds=p.ds, len=p.L, closed=p.closed, P=R3(p.P), T=R3(p.T, 4), R=R3(p.R, 4), k=R3(p.k, 4), hw=R3(p.hw, 2), wl=R3(ow[0], 2), wr=R3(ow[1], 2), rl=[int(x) for x in rails[0]], rr=[int(x) for x in rails[1]], f=[int(x) for x in f], a=(0 if pi_ == 0 else meta[pi_ - 1][0]) * main.ds, b=(0 if pi_ == 0 else meta[pi_ - 1][1]) * main.ds, tag='' if pi_ == 0 else meta[pi_ - 1][2]['tag'])); p.ow = ow; p.br = br; p.gp = gp; p.dk = dk
    S = lambda u: float(main.at(u % len(D['pts'])) * main.ds)
    AP = np.concatenate([p.P for p in paths]); AW = np.concatenate([np.maximum(*p.ow) for p in paths]); AB = np.concatenate([p.br | p.gp for p in paths]); AR = np.concatenate([p.R for p in paths]); X, Z = AP[:, 0], AP[:, 2]; m = D.get('terrain', {}).get('far', 60); tr = dict(box=(X.min() - m, X.max() + m, Z.min() - m, Z.max() + m))
    def near(x, z): d = np.hypot(X - x, Z - z); i = int(np.argmin(d - AW)); return d[i] - AW[i], i, float(np.arctan2(X[i] - x, Z[i] - z))
    if 'terrain' in D:
        t = D['terrain']; low = ~AB; dkm = np.concatenate([p.dk for p in paths]); water = t.get('water', -99.); tr['water'] = water
        def height(x, z):
            x, z = np.atleast_1d(x).astype(float), np.atleast_1d(z).astype(float); d = np.hypot(x[:, None] - X[None], z[:, None] - Z[None]) - AW[None]; dl = np.maximum(d[:, low & ~dkm], .3); w = dl ** -3.; base = (w * AP[low & ~dkm, 1]).sum(1) / w.sum(1); dm = dl.min(1); away = np.clip((dm - 1) / 22, 0, 1) ** 1.5
            h = base + away * (t['hill'] * (noise(x, z, t['freq'], 5) + .55) * (1 + 1.4 * np.clip((dm - 25) / 40, 0, 1))) + np.clip(dm / 4, 0, 1) * .18 * noise(x, z, .3, 9)
            if water > -50: h = base * np.exp(-dm / 9) + (1 - np.exp(-dm / 7)) * (water + .1 + t['hill'] * noise(x, z, t['freq'], 5)); h = np.where(dm > 30, h + (dm - 30) * .12, h)
            rh = np.hypot(AR[:, 0], AR[:, 2]); la = np.clip(((x[:, None] - X[None]) * AR[:, 0] + (z[:, None] - Z[None]) * AR[:, 2]) / rh, -AW - 1.5, AW + 1.5); ry = AP[:, 1] + la * AR[:, 1] / rh   # полотно наклонено в поворотах: земля ниже его нижнего края
            env = (np.where(AB | dkm, ry - 2.2, ry - .34) + .55 * np.maximum(d - .3, 0)).min(1); return np.minimum(h, env)
        g = 3.0; gx = np.arange(tr['box'][0], tr['box'][1] + g, g); gz = np.arange(tr['box'][2], tr['box'][3] + g, g); XX, ZZ = np.meshgrid(gx, gz); H = np.concatenate([height(a, b) for a, b in zip(np.array_split(XX.ravel(), 12), np.array_split(ZZ.ravel(), 12))]).reshape(XX.shape); nx, nz = len(gx), len(gz)
        i = np.arange(nx * nz).reshape(nz, nx); a, b, c, d = i[:-1, :-1].ravel(), i[:-1, 1:].ravel(), i[1:, 1:].ravel(), i[1:, :-1].ravel(); M.add('land', np.stack([XX, H, ZZ], -1), np.stack([XX, ZZ], -1) / 4, np.r_[np.stack([a, d, c], 1), np.stack([a, c, b], 1)])
        ex = np.r_[gx, np.full(nz - 2, gx[-1]), gx[::-1], np.full(nz - 2, gx[0])]; ez = np.r_[np.full(nx, gz[0]), gz[1:-1], np.full(nx, gz[-1]), gz[1:-1][::-1]]; eh = np.r_[H[0], H[1:-1, -1], H[-1][::-1], H[1:-1, 0][::-1]]   # холмы за краем, чтобы земля не обрывалась под небом
        mid = np.array((gx.mean(), gz.mean())); half = np.array((np.ptp(gx), np.ptp(gz))) / 2; up_ = np.array((0, 1.5, 6, 15, 26, 22)); out_ = np.array((0, 14, 45, 100, 180, 330)); dx, dz = (ex - mid[0]) / half[0], (ez - mid[1]) / half[1]; ln = np.hypot(dx, dz); FX, FZ = ex[None] + out_[:, None] * (dx / ln)[None], ez[None] + out_[:, None] * (dz / ln)[None]
        FH = eh[None] * np.exp(-out_ / 60)[:, None] + up_[:, None] * (.75 + .45 * noise(FX.ravel(), FZ.ravel(), .014, 8).reshape(FX.shape)); A = np.stack([FX, FH, FZ], -1); M.strip('land', np.swapaxes(A, 0, 1), np.swapaxes(np.stack([FX, FZ], -1) / 4, 0, 1), True, flip=False)
        bad = 0; tot = 0; mx = 0.   # проверка: трава нигде не выше дороги
        for p in paths:
            for k_ in np.linspace(-1, 1, 7):
                q = p.P + p.R * (k_ * (np.maximum(*p.ow) - .2))[:, None]; q = q[~(p.br | p.gp)]; fx = (q[:, 0] - gx[0]) / g; fz = (q[:, 2] - gz[0]) / g; ix = np.clip(fx.astype(int), 0, nx - 2); iz = np.clip(fz.astype(int), 0, nz - 2); u_, v_ = fx - ix, fz - iz
                y_ = np.where(v_ > u_, H[iz, ix] * (1 - v_) + H[iz + 1, ix] * (v_ - u_) + H[iz + 1, ix + 1] * u_, H[iz, ix] * (1 - u_) + H[iz, ix + 1] * (u_ - v_) + H[iz + 1, ix + 1] * v_); o_ = y_ - q[:, 1]; bad += int((o_ > 0).sum()); tot += len(o_); mx = max(mx, float(o_.max()))
        print(f'{n}: трава выше дороги в {bad} из {tot} точек, самое большое {mx:.2f} м')
        tr['ground'] = lambda x, z: float(height(x, z)[0]); tr['height'] = height; tr['terrain'] = 1
    else: tr['ground'] = lambda x, z: 0.
    (kitchen(M), yard(M, main)) if n == 'kitchen' else None; tr['yard'] = getattr(M, 'yard', None); tr['sh'] = D.get('sh', lambda u: u)
    if n == 'carnival': trestle(M, main, tr)
    if n not in ('moon', 'mad'):   # опоры мостов: только туда, где под мостом нет другой дороги
        last = -99.
        for i in range(main.n):
            if not main.br[i] or main.gp[i] or (n == 'carnival' and main.u[i] > 17) or ('nopost' in D and D['nopost'][0] < main.u[i] < D['nopost'][1]) or i * main.ds - last < 17: continue
            p = main.P[i]; g_ = FLOOR(p[0], p[2]) if n == 'kitchen' else tr['ground'](p[0], p[2]); q = np.concatenate([o.P[np.abs(o.P[:, 1] - p[1]) > 4] for o in paths])
            if p[1] - g_ < 2.5 or (len(q) and np.hypot(q[:, 0] - p[0], q[:, 2] - p[2]).min() < 10): continue
            last = i * main.ds
            for sg in (-1, 1):
                c = p + main.R[i] * sg * main.hw[i] * .62; k = 9; a = np.arange(k) / (k - 1) * 2 * pi; ys = [g_ - .6, g_ + .7, g_ + 1.0, p[1] - 2.2, p[1] - 1.2]; rs = [1.25, 1.2, .72, .62, 1.1]; M.strip('edge', np.stack([np.stack([c[0] + r_ * np.cos(a), np.full(k, y_), c[2] + r_ * np.sin(a)], 1) for y_, r_ in zip(ys, rs)]), np.stack([np.stack([a / pi * 2, np.full(k, y_ / 2)], 1) for y_ in ys]), False, flip=False)
    import tracks_deco; deco = tracks_deco.place(n, tr, near, lambda it, seed=3: scatter(tr, near, it, seed), main, paths, S, M)
    boxes = []; fr = np.random.default_rng(6)
    for u in D['boxes']:
        i = main.at(u); k = 5 if main.hw[i] > 6.2 else 4; bad = set(fr.choice(k, 2, False).tolist()) if n == 'mad' else (); boxes += [[round(i * main.ds, 1), round(float(x), 2)] + ([1] if j in bad else []) for j, x in enumerate(np.linspace(-1, 1, k) * (main.hw[i] - 1.6))]
    wis = []; r = np.random.default_rng(11); u = 1.2; bs = [S(q) for q in D['boxes']]
    while u < len(D['pts']) - .4:
        i = main.at(u); s0 = i * main.ds
        if not any(abs(s0 - q) < 12 for q in bs) and not gaps[max(0, i - 8):i + 16].any(): x0 = r.uniform(-.55, .55) * main.hw[i]; wis += [[round(s0 + k * 3., 1), round(float(np.clip(x0 - main.k[(i + k * 2) % main.n] * 25, -main.hw[i] + 1.2, main.hw[i] - 1.2)), 2)] for k in range(3)]
        u += r.uniform(.8, 1.25)
    out = dict(id=n, name=D['name'], laps=D['laps'], paths=J, ramps=[[round(S(a), 1), b, c, d, e] for a, b, c, d, e in D['ramps']], pads=[[round(S(a), 1), b] for a, b in D['pads']], boxes=boxes, wisps=wis, deco=deco, hz=[[q[0], q[1], round(S(q[2]), 1), *q[3:]] for q in D.get('hz', [])], water=tr.get('water', -99), box=[float(q) for q in tr['box']])
    json.dump(out, open(f'{HERE}/../art/trk_{n}.json', 'w', encoding='utf8'), ensure_ascii=False, separators=(',', ':')); M.write('trk_' + n)
    rad = 1 / np.abs(main.k).max(); sl = np.degrees(np.arcsin(np.abs(main.T[:, 1]))).max(); cross = [(round(main.u[i], 1), round(main.u[j], 1)) for i in range(0, main.n, 4) for j in range(i + 30, main.n - 30, 4) if np.hypot(*(main.P[i] - main.P[j])[[0, 2]]) < main.ow[0][i] + main.ow[1][j] + 2 and abs(main.P[i, 1] - main.P[j, 1]) < 6]
    print(f"{n}: длина {main.L:.0f} м, самый крутой поворот {rad:.1f} м (точка {main.u[np.abs(main.k).argmax()]:.1f}), уклон до {sl:.0f} град, провал {gaps.sum() * main.ds:.0f} м, касания {cross[:4]}")
    if '--plan' in sys.argv: plan(n, paths, out, sys.argv[sys.argv.index('--plan') + 1])
def plan(n, paths, o, d):
    from PIL import Image, ImageDraw
    b = o['box']; k = 640 / max(b[1] - b[0], b[3] - b[2]); im = Image.new('RGB', (640, 640), '#223'); g = ImageDraw.Draw(im); f = lambda x, z: ((x - b[0]) * k, (z - b[2]) * k)
    for m, L in o['deco'].items():
        for q in L: x, y = f(q[0], q[2]); g.ellipse([x - 2, y - 2, x + 2, y + 2], fill='#495')
    for p in paths:
        for i in np.argsort(p.P[:, 1]):
            if p.gp[i]: continue
            c = int(np.clip(110 + p.P[i, 1] * 2.2, 60, 250)); e = [p.P[i] - p.R[i] * p.hw[i], p.P[i] + p.R[i] * p.hw[i]]; g.line([f(e[0][0], e[0][2]), f(e[1][0], e[1][2])], fill=(c, c, 120), width=4)
    p = paths[0]
    for u in range(len(T[n]['pts'])): i = p.at(u); g.text(f(p.P[i, 0], p.P[i, 2]), str(u), fill='yellow')
    im.save(f'{d}/{n}.png')
if __name__ == '__main__':
    sys.path.insert(0, HERE)
    for n in [a for a in sys.argv[1:] if a in T] or T: make(n)
