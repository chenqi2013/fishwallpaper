#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
command -v xcodegen >/dev/null || { echo '请先安装 XcodeGen：brew install xcodegen'; exit 1; }
node scripts/embed.mjs
mkdir -p native/apple/Web/assets
for file in index.html style.css core.js art.js gl.js scene.js audio.js app.js; do
  cp "$file" native/apple/Web/
done
cp assets/pond.jpg assets/pond-data.js assets/favicon.svg native/apple/Web/assets/
python3 - <<'PY'
import json, pathlib, subprocess, shutil
root = pathlib.Path('native/apple')
for platform in ['iOS', 'Watch']:
    catalog = root / (platform + 'Assets.xcassets')
    icon = catalog / 'AppIcon.appiconset'
    icon.mkdir(parents=True, exist_ok=True)
    (catalog / 'Contents.json').write_text(json.dumps({'info': {'author': 'xcode', 'version': 1}}))
    subprocess.run(['sips', '-s', 'format', 'png', '-z', '1024', '1024', 'assets/app-icon.png', '--out', str(icon / 'icon.png')], check=True, stdout=subprocess.DEVNULL)
    entry = {'filename':'icon.png','idiom':'universal','platform':'ios' if platform == 'iOS' else 'watchos','size':'1024x1024'}
    (icon / 'Contents.json').write_text(json.dumps({'images':[entry], 'info':{'author':'xcode','version':1}}))
background = root / 'WatchAssets.xcassets' / 'PondBackground.imageset'
background.mkdir(parents=True, exist_ok=True)
shutil.copyfile('assets/pond.jpg', background / 'pond.jpg')
(background / 'Contents.json').write_text(json.dumps({'images':[{'filename':'pond.jpg','idiom':'universal'}], 'info':{'author':'xcode','version':1}}))
PY
xcodegen generate --spec native/apple/project.yml
