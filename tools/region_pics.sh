#!/usr/bin/env bash
# Takes the pictures of the regions from the game itself (Chrome + Python with Pillow):
#   assets/map_N.jpg  = small picture on the map of regions      assets/open_N.jpg = opening picture (the boss and zombies)
# Usage: bash tools/region_pics.sh            (all 21)
#        bash tools/region_pics.sh 10 18      (only these regions; needed after changing a look in LOOKS)
set -u
cd "$(dirname "$0")/.."
CH=""; for c in "/c/Program Files/Google/Chrome/Application/chrome.exe" "/c/Program Files (x86)/Google/Chrome/Application/chrome.exe" "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" "$(command -v google-chrome 2>/dev/null)"; do [ -n "$c" ] && [ -x "$c" ] && { CH="$c"; break; }; done
[ -z "$CH" ] && { echo "Chrome not found"; exit 1; }
export CH URL="file:///$(cygpath -m "$PWD" 2>/dev/null || echo "$PWD")/index.html" OUT="$(mktemp -d)"; OUT="$(cygpath -m "$OUT" 2>/dev/null || echo "$OUT")"; trap 'rm -rf "$OUT" 2>/dev/null' EXIT
shot() { "$CH" --headless=new --user-data-dir="$OUT/$1" --no-first-run --window-size="$2" --virtual-time-budget=7000 --screenshot="$OUT/$1.png" "$URL#$3" >/dev/null 2>&1; }; export -f shot
[ $# -eq 0 ] && set -- $(seq 1 21)
for n in "$@"; do printf 'map_%s 700,620 auto&nozombies&clean&level=%s\nopen_%s 960,540 auto&poster&level=%s\n' $n $n $n $n; done | xargs -P 5 -L1 bash -c 'shot "$@"' _
python - "$OUT" <<'PY'
import glob, os, sys
from PIL import Image
for f in sorted(glob.glob(sys.argv[1] + "/*.png")):
    im = Image.open(f).convert("RGB"); w, h = im.size; name = os.path.basename(f)[:-4]
    if name.startswith("map"):
        cw = w * 0.8; ch = min(h * 0.92, cw * 0.8875); im = im.crop((int(w * .1), int(h * .08), int(w * .9), int(h * .08 + ch))).resize((280, 248), Image.LANCZOS)
    im.save(f"assets/{name}.jpg", quality=74, optimize=True, progressive=True)
PY
ls assets/map_*.jpg assets/open_*.jpg | wc -l
