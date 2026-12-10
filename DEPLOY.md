# DEPLOY.md

How to build and deploy the fork (`tonigi/sugarizer`). Branch roles are in `CLAUDE.md`.

Everything is built from `toni-dev`, the fork's default branch. It is an ordinary branch: it only moves forward, so `git pull` is safe everywhere.

## Update toni-dev

`scripts/sync-toni-dev.sh [--push]` (run on a clean `toni-dev` checkout) fetches `origin` and `tonigi`, merges `origin/dev`, then merges each feature branch listed in `FEATURES` from `tonigi`. `--push` pushes `toni-dev` to `tonigi`, which triggers the CI build.

- **Conflicts:** `activities.json` conflicts when merging `feat/connect4`. `rerere` replays the recorded resolution and the script commits it; a new conflict is resolved by hand once, committed, then the script is rerun.
- **New feature:** add it to `FEATURES` in the script, commit on `toni-dev`, sync.

## Build

1. `scripts/electron/make-electron.sh <linux|snap|mac|win> [full]` copies the current checkout to `.build/electron`, minimizes with grunt (skipped by `full`), and runs electron-builder. Output: `.build/electron/dist`. `SRC=<dir>` builds another tree.
2. The package version is the root `package.json` version; a revision goes in the file name (`Sugarizer-2.0.0-toni.1-x64.AppImage`) because electron-builder drops semver build metadata. Set `REVISION=2` for the next build of the same version; CI uses the run number.
3. Mac packaging: `make-electron.sh mac` (try `full` first for speed). Windows from a Mac may need Wine.
4. To try the app without packaging: `npm install && npm start` in the `toni-dev` checkout, then `git restore package-lock.json`.

`.build/` is git-ignored (`.git/info/exclude`).

## CI

`.github/workflows/electron-build.yml` builds the Linux `.deb` and AppImage on every push to `toni-dev` and keeps them as artifacts for 1 day. Pushes build without minification (`make-electron.sh linux full`, a few minutes); for a smaller release package run the workflow manually (Actions -> Build Electron Packages -> Run workflow) with "minify" ticked, which adds about 5 minutes. npm and Electron downloads are cached between runs. The upstream dev.sugarizer.org deploy workflow (`main.yml`) is removed on this branch; if a sync with upstream reports a modify/delete conflict on it, keep it deleted (`git rm .github/workflows/main.yml`).

## Update a remote installation

- **Web/server install:** `git fetch tonigi && git checkout toni-dev && git pull` in the remote checkout, restart Sugarizer Server if used (separate repo), and hard-refresh the browser. `activities.json` must list new activities and bumped `version` values (used by the desktop and mobile apps).
- **Electron install:** download the artifact from the GitHub Actions run (or copy `.build/electron/dist`), install over the old version.
- **Cordova/mobile:** rebuild with the Cordova toolchain from `toni-dev` and reinstall.
- **Machines still on `disposable-build-branch-dev`:** switch once with `git fetch tonigi && git checkout -B toni-dev tonigi/toni-dev`.
