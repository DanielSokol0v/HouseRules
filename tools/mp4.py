# blender -b --factory-startup -P mp4.py -- a.avi:с_секунды:до_секунды,b.avi:.. выход.mp4 кбит : склейка записей Godot со звуком
import bpy, sys
src, dst, rate = sys.argv[sys.argv.index('--') + 1:]; S = bpy.context.scene; R = S.render; st = S.sequence_editor_create().sequences; at = 1
R.resolution_x, R.resolution_y, R.resolution_percentage, R.fps = 1280, 720, 100, 30; S.view_settings.view_transform = 'Standard'
for k, one in enumerate(src.split(',')):
    f, a, b = one.rsplit(':', 2); a, b = int(float(a) * 30), int(float(b) * 30)
    for q in (st.new_movie(f'v{k}', f, 1, at - a, fit_method='FIT'), st.new_sound(f's{k}', f, 2, at - a)): q.frame_final_start = at; q.frame_final_end = at + b - a
    at += b - a
S.frame_start, S.frame_end = 1, at - 1; R.use_sequencer = True; R.use_compositing = False; R.image_settings.file_format = 'FFMPEG'; f = R.ffmpeg; f.format = 'MPEG4'; f.codec = 'H264'; f.constant_rate_factor = 'NONE'; f.video_bitrate = int(rate); f.maxrate = int(rate) * 2; f.minrate = 0; f.buffersize = int(rate) * 3; f.gopsize = 60; f.ffmpeg_preset = 'GOOD'
f.audio_codec = 'AAC'; f.audio_bitrate = 160; f.audio_mixrate = 48000; R.filepath = dst; bpy.ops.render.render(animation=True); print('MP4', dst, S.frame_end)
