#!/bin/bash
# movie.sh выход.avi порт секунд доп.параметры : запись хозяина комнаты, ещё 6 игроков без окна
G="/f/SteamLibrary/steamapps/common/Godot Engine/godot.windows.opt.tools.64.exe"; o=$1; p=$2; n=$3; shift 3; N=(Лёха Маша Дима Катя Саня Оля); T=$((n+40))
X=""; [[ "$*" == *--skip* ]] && X=--skip
for k in 0 1 2 3 4 5; do timeout $T "$G" --headless --max-fps 30 --path . --audio-driver Dummy -- --auto --join --wait=1 --name=${N[$k]} --port=$p --sec=$T $X >/dev/null 2>&1 & done
timeout $((n+60)) "$G" --path . --resolution 1280x720 --write-movie $o --fixed-fps 30 -- --auto --host --n=7 --name=Аня --port=$p --sec=$n "$@" 2>&1 | grep -A2 -E "SCRIPT|SHADER|BYE"
