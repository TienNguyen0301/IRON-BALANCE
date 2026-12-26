#!/bin/bash
# bash tools/modelgen/fit.sh THU_MUC_STAGE [--raw|--fit] ten...   dung khoi roi nan/son (4 tien trinh song song)
BL="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"; D="$1"; shift
F=""; case "$1" in --*) F="$1"; shift;; esac
N=4; i=0; declare -a G
for a in "$@"; do G[$((i%N))]+=" $a"; i=$((i+1)); done
for k in "${!G[@]}"; do
 ( "$BL" -b --factory-startup --python-exit-code 1 -P tools/modelgen/run.py -- --stage1 "$D" ${G[$k]} > "$D/log$k.txt" 2>&1 || { echo "FAIL:${G[$k]}"; grep -A25 -E "Traceback|manh chua" "$D/log$k.txt" | tail -14; exit 1; }
   OMP_NUM_THREADS=2 python tools/modelgen/paint.py "$D" $F ${G[$k]} 2>&1 | tail -12 ) &
done; wait
