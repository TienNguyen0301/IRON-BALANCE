#!/bin/bash
# bash tools/godot.sh THAM_SO...   goi dung ban Godot da cai bang winget (hoac bien GODOT)
G="${GODOT:-$(ls "$LOCALAPPDATA"/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_*/Godot_v*_console.exe 2>/dev/null | tail -n 1)}"
exec "$G" "$@"
