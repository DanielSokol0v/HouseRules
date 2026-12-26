#!/bin/bash
# Собирает build/HouseRules/HouseRules.exe и рядом две dll для Steam. Godot из Steam плагин не грузит: скопируйте его exe в другую папку и укажите в GODOT. Запуск из Git Bash: bash tools/build_game.sh
cd "$(dirname "$0")/.."
"${GODOT:-/f/SteamLibrary/steamapps/common/Godot Engine/godot.windows.opt.tools.64.exe}" --headless --path . --export-release Windows build/HouseRules/HouseRules.exe 2>&1 | grep -E "ERROR|rror:" | grep -vE "leaked|in use at exit|PagedAll"
ls -la build/HouseRules
