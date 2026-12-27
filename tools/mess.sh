#!/bin/sh
# гора «Кучи малы»: Blender -> art. sh tools/mess.sh лучей; GODOT=путь
cd "$(dirname "$0")/.."; B="/c/Program Files/Blender Foundation/Blender 4.2/blender.exe"; T=${TMP_LOG:-/tmp}
rm -f art_src/mm_*.bin art/mm_*.res; PYTHONUNBUFFERED=1 "$B" -b --factory-startup -P art_src/mess_map.py -- art_src $1 > "$T/mm.log" 2>&1; grep "rror\|НЕТ\|ЧАСТЕЙ\|СВЕТ" "$T/mm.log" | cut -c1-300
"$GODOT" --headless --path . -s tools/pack_house.gd -- mess_room $(ls art_src/mm_*.bin | xargs -n1 basename | sed 's/\.bin$//') 2>&1 | grep -E "ERROR" | head -5
ls -la art/mm_*.res art/mess_col.res | awk '{s+=$5} END{print "МБ",s/1e6}'
