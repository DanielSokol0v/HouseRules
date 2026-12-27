#!/bin/sh
# арены «Дикой потасовки»: Blender -> art. sh tools/wild.sh лучей карта…; GODOT=путь
cd "$(dirname "$0")/.."; B="/c/Program Files/Blender Foundation/Blender 4.2/blender.exe"; T=${TMP_LOG:-/tmp}; S=$1; shift
for n in "$@"; do rm -f art_src/w${n}_*.bin; PYTHONUNBUFFERED=1 "$B" -b --factory-startup -P art_src/wild_map.py -- art_src $S $n > "$T/w_$n.log" 2>&1; grep "rror\|line\|НЕТ\|ЧАСТЕЙ\|СВЕТ" "$T/w_$n.log" | cut -c1-300
grep -q ГОТОВО "$T/w_$n.log" || continue; rm -f art/w${n}_*.res
"$GODOT" --headless --path . -s tools/pack_house.gd -- $(ls art_src/w${n}_??.bin | xargs -n1 basename | sed 's/\.bin$//') 2>&1 | grep -E "ERROR"; done; ls -la art/w*_??.res | awk '{s+=$5} END{print "МБ",s/1e6}'
