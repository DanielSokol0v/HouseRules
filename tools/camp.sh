#!/bin/sh
# модели лагеря: Blender -> art_src -> art. sh tools/camp.sh [имена]; GODOT=путь
cd "$(dirname "$0")/.."; B="/c/Program Files/Blender Foundation/Blender 4.2/blender.exe"; T=${TMP_LOG:-/tmp}
if [ $# -gt 0 ]; then "$B" -b --factory-startup -P art_src/camp.py -- art_src "$@" > "$T/camp0.log" 2>&1; L=$(printf 'c_%s ' "$@")
else for i in 0 1 2 3 4 5; do "$B" -b --factory-startup -P art_src/camp.py -- art_src $i/6 > "$T/camp$i.log" 2>&1 & done; wait; L=$(ls art_src/c_*.bin | xargs -n1 basename | sed 's/\.bin$//'); fi
grep -hE "Error|НЕТ|camp_kit.py.*line" "$T"/camp?.log
"$GODOT" --headless --path . -s tools/pack_house.gd -- $L 2>&1 | grep -E "ERROR|готово"; "$GODOT" --headless --path . -s tools/lod.gd -- $L 2>&1 | grep -E "ERROR|УПРОЩЕНО"
# твёрдые коробки всех моделей одним файлом
P=${PYTHON:-python}; "$P" -c "
import json,glob,os
d={os.path.basename(f)[4:-5]:json.load(open(f)) for f in sorted(glob.glob('art_src/col_*.json'))}
json.dump(d,open('art/camp_col.json','w'),separators=(',',':')); print('коробок',sum(map(len,d.values())))"
