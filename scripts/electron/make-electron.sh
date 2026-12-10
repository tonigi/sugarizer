#!/bin/bash
# Build Sugarizer packages with electron-builder from the integration branch.
# Usage: [REVISION=n] scripts/electron/make-electron.sh <linux|snap|mac|win> [full]
#   full: skip the grunt minimize step (bigger files, faster build)
#   Package version = version of the source package.json (e.g. 2.0.0). electron-builder drops semver
#   build metadata ("+toni.1"), so the revision goes in the file name instead: Sugarizer-2.0.0-toni.1-x64.AppImage.
#   Bump REVISION for each new build of the same upstream version.
#   SRC=<dir> overrides the source tree (CI uses its checkout).
#   Reproducible install: if scripts/electron/package-lock.<target>.json exists it is used with `npm ci`
#   (electron-builder is pinned in package.json.<target>). Refresh it with `npm install --package-lock-only`.
# Source: the checkout this script lives in (normally toni-dev). Work dir: .build/electron. Output: .build/electron/dist
# Adapted from llaske/sugarizer-electron.
set -e

HERE=$(cd "$(dirname "$0")" && pwd)
MAIN=$(dirname "$(git -C "$HERE" rev-parse --path-format=absolute --git-common-dir)")
SRC=${SRC:-$(git -C "$HERE" rev-parse --show-toplevel)}
WORK=$MAIN/.build/electron
TARGET=$1
[ "$2" = "full" ] && FULL=1
case "$TARGET" in
	mac|win|snap|linux) ;;
	*) echo "ERROR: provide an output target: linux, snap, mac or win"; exit 1 ;;
esac
[ -d "$SRC" ] || { echo "ERROR: source tree $SRC missing"; exit 1; }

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
	# --ignore-scripts: skip native builds of root devDependencies (canvas needs cairo); grunt does not use them
	npm install --no-save --ignore-scripts grunt grunt-contrib-jshint grunt-contrib-nodeunit grunt-terser
	npx grunt -v
	rm -rf node_modules
fi

cp "$HERE/package.json.$TARGET" package.json
BASE=$(node -p 'require("'"$SRC"'/package.json").version')
VERSION="$BASE"
REV="toni.${REVISION:-1}"
node -e 'const f="package.json",p=JSON.parse(require("fs").readFileSync(f));p.version=process.argv[1];require("fs").writeFileSync(f,JSON.stringify(p,null,2))' "$VERSION"
echo "--- Version $VERSION (file name revision $REV)"
sed -i -e "s/\({\"id\": \"org.sugarlabs.TurtleBlocksJS\",.*\},\)//" activities.json
sed -i -e "s/\({\"id\": \"org.somosazucar.JappyActivity\",.*\},\)//" activities.json
rm -f activities.json-e

echo --- Create package
cp "$HERE/entitlements.mac.plist" res
mkdir -p build/icons
cp res/icon/electron/icon-512.png build/icons/512x512.png
rm -f package-lock.json
if [ -f "$HERE/package-lock.$TARGET.json" ]; then
	cp "$HERE/package-lock.$TARGET.json" package-lock.json
	npm ci
else
	echo "WARNING: no lockfile for $TARGET, using npm install (not reproducible)"
	npm install
fi
npm run dist -- --publish never --config.artifactName='${productName}-${version}-'"$REV"'-${arch}.${ext}'
cp -r dist/* "$WORK/dist"

runtime=$(( $(date +%s) - start ))
echo "Runtime: $((runtime / 60))m $((runtime % 60))s. Output: $WORK/dist"
