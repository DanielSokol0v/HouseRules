#!/bin/bash
# Лепит зверей и печёт их текстуры, по четыре сразу: bash tools/bake_animals.sh [имена]
cd "$(dirname "$0")/.."; B="/c/Program Files/Blender Foundation/Blender 4.2/blender.exe"
printf '%s\n' ${@:-rat ox tiger rabbit dragon snake horse goat monkey rooster dog pig} | xargs -P 4 -I{} "$B" -b --factory-startup -P art_src/animals.py -- art_src {} 2>&1 | grep -E "ЗВЕРЬ|Error|line"
