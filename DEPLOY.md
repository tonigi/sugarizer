# DEPLOY.md

How to build and deploy the fork (`tonigi/sugarizer`). Branch roles are in `CLAUDE.md`.

## Read this first

- **Bootstrap:** `scripts/` exists only on `feat/ci-electron-build`, not on `dev`. From `dev`, run `git show feat/ci-electron-build:scripts/make-build-branch.sh | sh -s -- --push`. Afterwards use `.build/branch/scripts/make-build-branch.sh`.
- **Never commit on `disposable-build-branch-dev`.** It is reset and force-pushed on every rebuild. Fix things on the feature branch, then rebuild.
- **Conflicts:** `activities.json` conflicts when merging `feat/connect4`. `rerere` replays the recorded resolution; a new conflict is resolved by hand once, committed in `.build/branch`, then the script is rerun.
- **Mac packaging:** `scripts/electron/make-electron.sh mac` (try `full` first for speed). Windows from a Mac may need Wine.
- **Remote machines:** the branch is force-pushed, so use `git reset --hard`, never `git pull`.
- **Cleanup:** `.build/` is git-ignored (`.git/info/exclude`). `npm install` rewrites `package-lock.json`; `git restore package-lock.json` afterwards.
- **Fork default branch:** `disposable-build-branch-dev`. The Electron workflow (`.github/workflows/electron-build.yml`) triggers on pushes to it. It has not been verified yet.

## Build

1. `scripts/make-build-branch.sh [--push]` fetches `origin` and `tonigi`, resets `.build/branch` to `origin/dev` and merges every branch in `FEATURES` (edit that list in the script when adding a feature). `--push` force-pushes with lease to `tonigi`.
2. `.build/branch/scripts/electron/make-electron.sh <linux|snap|mac|win> [full]` copies `.build/branch` to `.build/electron`, minimizes with grunt (skipped by `full`), and runs electron-builder. Output: `.build/electron/dist`. The package version is the root `package.json` version; a revision goes in the file name (`Sugarizer-2.0.0-toni.1-x64.AppImage`) because electron-builder drops semver build metadata. Set `REVISION=2` for the next build of the same version.
3. To try the app without packaging: `cd .build/branch && npm install && npm start`.

## Update a remote installation

- **Web/server install:** `git fetch tonigi && git checkout disposable-build-branch-dev && git reset --hard tonigi/disposable-build-branch-dev` in the remote checkout, restart Sugarizer Server if used (it is a separate repo), and hard-refresh the browser. `activities.json` must list new activities and bumped `version` values (used by the desktop and mobile apps).
- **Electron install:** download the artifact from the GitHub Actions run (or copy `.build/electron/dist`), install over the old version.
- **Cordova/mobile:** rebuild with the Cordova toolchain from the branch and reinstall.
