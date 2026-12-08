#!/usr/bin/env bash
# Builds the browser version into build/web.  Usage: GODOT=/path/to/godot4.3 scripts/export_web.sh
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
rm -rf build/web && mkdir -p build/web
"$GODOT" --headless --export-release "Web" build/web/index.html
python3 scripts/inject_wasm_shim.py build/web
python3 - <<'PY'
p = "build/web/index.html"
h = open(p).read()
js = open("scripts/audio_unlock.js").read() + "\n" + open("scripts/dpr_cap.js").read()
h = h.replace("<head>", "<head>\n<script>\n" + js + "\n</script>", 1)
h = h.replace("</title>", "</title>\n<link rel=\"artifact-thumbnail\" href=\"thumb.jpg\">", 1)
open(p, "w").write(h)
PY
python3 -c "
from PIL import Image
Image.open('assets/scenes/home_street/sunset.jpg').resize((640,360)).save('build/web/thumb.jpg', quality=85)"
cp assets/ui/icon_180.png build/web/index.apple-touch-icon.png
cp assets/ui/icon.png build/web/index.icon.png
echo "Web build ready in build/web"
