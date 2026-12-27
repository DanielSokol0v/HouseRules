#!/bin/sh
# карты «ТАКТИКИ»: чертёж -> Blender -> art. sh tools/tact.sh лучей карта…; GODOT=путь
cd "$(dirname "$0")/.."; B="/c/Program Files/Blender Foundation/Blender 4.2/blender.exe"; T=${TMP_LOG:-/tmp}; S=$1; shift
for n in "$@"; do rm -f art_src/tm_${n}_*.bin art/tm_${n}_*.res; PYTHONUNBUFFERED=1 "$B" -b --factory-startup -P art_src/tact_map.py -- art_src $n $S > "$T/tm_$n.log" 2>&1; grep "rror\|НЕТ\|ЧАСТЕЙ\|СВЕТ" "$T/tm_$n.log" | cut -c1-300
"$GODOT" --headless --path . -s tools/pack_house.gd -- $(ls art_src/tm_${n}_*.bin | xargs -n1 basename | sed 's/\.bin$//') 2>&1 | grep -E "ERROR"; done; ls -la art/tm_*.res | awk '{s+=$5} END{print "МБ",s/1e6}'
