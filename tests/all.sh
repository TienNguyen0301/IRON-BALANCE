#!/bin/bash
# bash tests/all.sh [SO_LUONG]   chay moi nhom kiem tra, mac dinh 3 nhom cung luc (moi nhom mot Godot, can khoang 1 GB RAM).
# Chi tiet tung nhom nam o build/test/. Vai nhom: ONLY="shop|levels" bash tests/all.sh
cd "$(dirname "$0")/.." || exit 1
mkdir -p build/test
one() {
	set -- $1
	local f="build/test/$(echo "$*" | tr ' :' '__').txt" k=$1 s; shift
	case $k in
		code) s="tests/tools/check_code.gd" ;;
		T) s="tests/test_$1.gd"; set -- ;;
		P) s="tests/test_flail.gd"; set -- -- --part=$1 ;;
		C) s="tests/test_chu.gd"; set -- -- --part=$1 --muc=$2 --co=$3 ;;
	esac
	timeout 240 bash tools/godot.sh --headless --path . -s "$s" "$@" > "$f" 2>&1
	local n; n=$(grep -hoE "[0-9]+ dat, [0-9]+ hong" "$f" | tail -1)
	echo "$(basename "$f" .txt): ${n:-KHONG CHAY XONG, xem $f}"
	grep -hE "HONG|SCRIPT ERROR" "$f" | cut -c1-200 | head -3
}
export -f one
printf '%s\n' "code" "T giaodien" "T kyxao" "T toiuu" "T kinhdoanh" "T ondinh" "T dauhang" "T trandanh" \
	"P hands" "P skills" "P shop" "P rules" "P levels:1-1" "P levels:18-18" "P levels:30-30" \
	"C menu moi 540x1170" "C menu giua 540x960" "C menu du 540x1170" "C crew du 540x960" "C battle giua 540x960" "C duel giua 540x960" |
	grep -E "${ONLY:-.}" | xargs -P "${1:-3}" -d '\n' -I{} bash -c 'one "{}"'
