#!/bin/sh
# Мясник: лепка -> упаковка -> упрощённые копии. GODOT=путь sh tools/butcher.sh
cd "$(dirname "$0")/.."; "/c/Program Files/Blender Foundation/Blender 4.2/blender.exe" -b --factory-startup -P art_src/butcher.py -- art_src 2>&1 | grep -E "Error|line|МЯСНИК|точка"
"$GODOT" --headless --path . -s tools/pack_animals.gd -- butcher 2>&1 | grep -E "ERROR|готово"; "$GODOT" --headless --path . -s tools/lod.gd -- butcher 2>&1 | grep -E "ERROR|УПРОЩЕНО"
