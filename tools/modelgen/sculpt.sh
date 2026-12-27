#!/bin/bash
# bash tools/modelgen/sculpt.sh THU_MUC_CU THU_MUC_MOI SO_TAM_GIAC ten...   khoi lien -> giam mat -> son (moi ten mot tien trinh)
BL="${BLENDER:-/c/Program Files/Blender Foundation/Blender 5.3/blender.exe}"; A="$1"; B="$2"; K="$3"; shift 3
for n in "$@"; do ( export OMP_NUM_THREADS=2 OPENBLAS_NUM_THREADS=2
 { [ -n "$SKIP" ] || python tools/modelgen/sculpt.py "$A" "$B" $n; } && "$BL" -b --factory-startup --python-exit-code 1 -P tools/modelgen/remesh.py -- "$A" "$B" $K $n > "$B/$n.log" 2>&1 || tail -5 "$B/$n.log"
 grep "REMESH\|UV "  "$B/$n.log"; python tools/modelgen/paint.py "$B" --keep $n 2>&1 | cut -c1-260 ) & done; wait
