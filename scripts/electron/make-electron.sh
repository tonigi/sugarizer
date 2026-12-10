#!/bin/bash
# Build Sugarizer packages with electron-builder from the integration branch.
# Usage: [REVISION=n] scripts/electron/make-electron.sh <linux|snap|mac|win> [full]
#   full: skip the grunt minimize step (bigger files, faster build)
#   Package version = version of .build/branch/package.json + "-$REVISION" (default 1), e.g. 2.0.0-1.
#   Bump REVISION for each new build of the same upstream version.
# Source: .build/branch (see scripts/make-build-branch.sh). Work dir: .build/electron. Output: .build/electron/dist
# Adapted from llaske/sugarizer-electron.
set -e

HERE=$(cd "$(dirname "$0")" && pwd)
MAIN=$(dirname "$(git -C "$HERE" rev-parse --path-format=absolute --git-common-dir)")
SRC=$MAIN/.build/branch
WORK=$MAIN/.build/electron
TARGET=$1
[ "$2" = "full" ] && FULL=1
case "$TARGET" in
	mac|win|snap|linux) ;;
	*) echo "ERROR: provide an output target: linux, snap, mac or win"; exit 1 ;;
esac
[ -d "$SRC" ] || { echo "ERROR: $SRC missing, run scripts/make-build-branch.sh first"; exit 1; }

start=$(date +%s)
echo --- Init
mkdir -p "$WORK/sugarizer" "$WORK/dist"
rm -rf "$WORK/sugarizer"/* "$WORK/dist"/*

echo --- Copying content
rsync -a --exclude-from="$HERE/exclude.electron" "$SRC"/ "$WORK/sugarizer"
cd "$WORK/sugarizer"
rm -rf activities/Jappy.activity activities/TurtleBlocksJS.activity
cp "$HERE/etoys_remote.index.html" activities/Etoys.activity/index.html
sed -i -e 's/class="offlinemode"//' activities/Scratch.activity/index.html
rm -f activities/Scratch.activity/index.html-e

if [ -z "$FULL" ]; then
	echo --- Minimize
	npm install grunt grunt-contrib-jshint grunt-contrib-nodeunit grunt-terser
	npx grunt -v
	rm -rf node_modules
fi

cp "$HERE/package.json.$TARGET" package.json
BASE=$(node -p 'require("'"$SRC"'/package.json").version')
VERSION="$BASE-${REVISION:-1}"
node -e 'const f="package.json",p=JSON.parse(require("fs").readFileSync(f));p.version=process.argv[1];require("fs").writeFileSync(f,JSON.stringify(p,null,2))' "$VERSION"
echo "--- Version $VERSION"
sed -i -e "s/\({\"id\": \"org.sugarlabs.TurtleBlocksJS\",.*\},\)//" activities.json
sed -i -e "s/\({\"id\": \"org.somosazucar.JappyActivity\",.*\},\)//" activities.json
rm -f activities.json-e

echo --- Create package
cp "$HERE/entitlements.mac.plist" res
mkdir -p build/icons
cp res/icon/electron/icon-512.png build/icons/512x512.png
npm install --save
npm install electron-builder --save-dev
npm run dist
cp -r dist/* "$WORK/dist"

runtime=$(( $(date +%s) - start ))
echo "Runtime: $((runtime / 60))m $((runtime % 60))s. Output: $WORK/dist"
