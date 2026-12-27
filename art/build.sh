#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
BLENDER="$HOME/Developer/Tools3D/Blender.app/Contents/MacOS/Blender"

run() {
  local script="$1"
  shift
  "$BLENDER" -b -t 4 --factory-startup --python-exit-code 1 -P "$script" -- "$@" | grep -E 'TRIANGLES|USDZ|DONE|Error|Traceback|File "' || [ "${PIPESTATUS[0]}" -eq 0 ]
}

what="${1:-all}"
/usr/bin/python3 textures.py
/usr/bin/python3 sky.py
[[ $what == all || $what == backdrop ]] && run backdrop.py
[[ $what == all || $what == table ]] && run table.py final
[[ $what == all || $what == mats ]] && run mats.py final
[[ $what == all || $what == tokens ]] && run tokens.py
[[ $what == all || $what == ui ]] && run ui.py
[[ $what == all || $what == toys ]] && run toys.py final
[[ $what == all || $what == sheet ]] && /usr/bin/python3 sheet.py
/usr/bin/python3 check.py
