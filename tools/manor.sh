#!/bin/sh
# поместье: после art_src/manor.py собрать модели, свет и ходы. GODOT=путь sh tools/manor.sh
cd "$(dirname "$0")/.."; L=$(ls art_src/manor_lf_*.bin | sed 's/.*manor_lf/manor_lf/;s/.bin//')
"$GODOT" --headless --path . -s tools/pack_house.gd -- lm_manor manor_room manor_props $L 2>&1 | grep -E "ERROR|готово"; "$GODOT" --headless --path . -s tools/split.gd 2>&1 | grep -E "ERROR|РАЗ"
"$GODOT" --headless --path . -s tools/lod.gd -- manor_props_0 manor_props_1 manor_props_2 manor_props_3 manor_props_4 manor_props_5 manor_props_6 manor_props_7 manor_props_8 manor_props_9 manor_props_10 manor_props_11 2>&1 | grep -E "ERROR|УПРОЩ"; "$GODOT" --headless --path . -s tools/nav_manor.gd 2>&1 | grep -E "ERROR|ХОДЫ|НЕ "
