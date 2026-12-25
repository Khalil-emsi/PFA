#!/usr/bin/env bash
# Usage: vm-keys.sh <vm> <key>...   keys: enter down up left right tab esc space pgdn f10 bksp, or text:<string>
vb="/c/Program Files/Oracle/VirtualBox/VBoxManage.exe"; vm="$1"; shift
for key in "$@"; do
  case "$key" in
    enter) c="1c 9c";; esc) c="01 81";; tab) c="0f 8f";; space) c="39 b9";; f10) c="44 c4";;
    up) c="e0 48 e0 c8";; down) c="e0 50 e0 d0";; left) c="e0 4b e0 cb";; right) c="e0 4d e0 cd";; pgdn) c="e0 51 e0 d1";; bksp) c="0e 8e";;
    text:*) "$vb" controlvm "$vm" keyboardputstring "${key#text:}"; sleep 0.5; continue;;
    *) echo "unknown key: $key" >&2; exit 1;;
  esac
  "$vb" controlvm "$vm" keyboardputscancode $c; sleep 0.5
done
