# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

Sugarizer is an HTML5/JavaScript learning platform (a port of Sugar). The same source tree is shipped as a web app, an Electron desktop app (`main.js`, `preload.js`) and a Cordova mobile app (`config.xml`). There is no bundling step for development: files are served/loaded as-is. See `docs/architecture.md` and `docs/tutorial.md` for details.

## Commands

- `npm install` then `npm start` — run the Electron desktop app (`npm start -- --window` for windowed; other args: `--sdebug`, `--logoff`, `--init`, `--launch <activityid>`).
- Web: open `index.html` in a browser started with local file access allowed (e.g. `chrome --allow-file-access-from-files file:///<path>/index.html`), or serve via Sugarizer Server (separate repo).
- `npm run test:unit` — Jest + Vue Test Utils specs in `tests/*.spec.js` (UI components in `js/components`). Single test: `npx vue-cli-service test:unit tests/dialog.spec.js`. `npm run test:coverage` for coverage.
- `npm run lint` — ESLint (vue3-essential + eslint:recommended).
- Legacy browser tests for Sugar-Web datastore/presence: open `test/index.html` in a browser.
- `npx grunt` — terser-minifies `lib/*.js`, `js/*.js`, `activities/**/*.js` (release build step; avoid committing minified output).
- `npm run dist` — electron-builder packaging. `npm run docs` — JSDoc (this deletes and regenerates `docs/`, which also holds hand-written markdown, so be careful).
- `node scripts/checkDefaultLanguage.js` — compares locale strings against `en`.

## Architecture

Three layers:

1. **Sugarizer Core** (`index.html`, `js/`): Vue 3 app (`lib/vue.global.prod.js`, loaded via script tags, not a build). `js/app.js` bootstraps; `js/screens/*` are the main views (home, list, journal, neighborhood, settings, login); `js/components/*` are reusable Vue components; `js/modules/*` are non-UI services (settings, user, journal, activities, server, i18next, xocolor, tutorial, stats). `js/modules/platform/` holds platform-specific glue. `inapp.html`/`js/inapp.js` and `sandbox.html`/`js/screens/sandbox.js` are alternate entry points.
2. **Sugar-Web** (`lib/sugar-web/`): library every activity uses for toolbar/graphics, Journal `datastore` (metadata in localStorage, data in IndexedDB; or remote server in web-app mode), `presence` (multi-user collaboration), `env`, and `bus/sugarizer.js`. Activities talk to the core through it.
3. **Activities** (`activities/*.activity/`): each is an independent web app launched by redirecting the browser to its own `index.html`. Standard layout: `activity/activity.info` + icon, `index.html`, `js/`, `css/`, `locales/*.json`, `lib/`. They must use Sugar-Web but may use any framework (vanilla, Vue, React, Enyo…). `activities/ActivityTemplate/` (VanillaJS and VueJS) is the scaffold for new ones.

### Activity look and feel (reference: MazeWeb, Gridpaint)
New activities should copy `activities/ActivityTemplate/VanillaJS` and follow the same shape as MazeWeb/Gridpaint:

- **Files**: `index.html`, `js/loader.js` (requirejs config: `baseUrl: "lib"`, `paths.activity: "../js"`, then `requirejs(["activity/activity"])`), `js/activity.js` as an AMD `define([...], fn)` that wraps everything in `requirejs(['domReady!'], ...)` and calls `activity.setup()` first. Activity-specific modules go in `js/` and are loaded as `activity/<name>`.
- **`index.html` head**: the viewport meta (`user-scalable=no ... viewport-fit=cover`); the two `lib/sugar-web/graphics/css/sugar-96dpi.css` / `sugar-200dpi.css` links split by the `device-width: 1200px` media query; `css/activity.css`; `css/introjs.css` + `lib/intro.js`; `<script data-main="js/loader" src="lib/require.js">`; and `../../cordova.js` (resolves in the Cordova build). Wrap `lib/intro.js` and other non-AMD scripts in the `module = undefined` guard (`if (typeof module === 'object') {window.module = module; module = undefined;}` … restore afterwards) so Electron's `module` global doesn't break them.
- **Layout**: a `<div id="main-toolbar" class="toolbar">` (55px, dark `#282828`) containing `<button class="toolbutton" id="…">` elements, followed by `<div id="canvas">` (absolutely positioned at `top: 55px`, default background `#c0c0c0`; MazeWeb overrides to `#101010`). Everything is sized in the viewport, no page scrolling (`overflow: hidden` on body/canvas where the activity is a game).
- **Toolbar order**: `#activity-button` first (shows `activity/activity-icon.svg`, auto-coloured with the user's XO colours by sugar-web); activity-specific buttons next (e.g. network/presence, restart, clear); then right-aligned `pull-right` buttons in this order from the right: `#stop-button`, `#fullscreen-button`, `#help-button`. Buttons are icon-only; the icon is a CSS `background-image` per id in `css/activity.css` (`../icons/*.svg`, or the shared `../lib/sugar-web/graphics/icons/...`), and `title` gives the tooltip.
- **Fullscreen**: `#fullscreen-button` hides the toolbar, sets `#canvas` `top: 0`, and reveals an absolutely-positioned `#unfullscreen-button` (45px, `view-return.svg`, `visibility: hidden` by default) at top-right; the click handler also re-computes the canvas size.
- **Icons**: flat SVGs using the Sugar `<!ENTITY fill_color>` / `<!ENTITY stroke_color>` DOCTYPE entities (white fill, black stroke by default) so sugar-web can recolour them; 50×50 viewBox for `activity-icon.svg`.
- **Tutorial**: `lib/tutorial.js` builds an intro.js tour from `l10n.get("Tuto…")` strings (`TutoExplainTitle/Content`, one `Tuto<Element>Title/Content` pair per toolbar button or canvas, plus `TutoPrev`/`TutoNext`/`TutoEnd`). It uses `tooltipClass: 'customTooltip'`, `showBullets: false`, `exitOnOverlayClick: false`, and filters out steps whose element is missing or hidden. The `.introjs-*` / `.customTooltip` styling block (grey `#808080` header, Helvetica, `dialog-cancel.svg` skip button, `go-left/right.svg` arrows) is copied verbatim into each activity's `css/activity.css`.
- **Localization**: `l10n.init(language)` is called from `env.getEnvironment(...)` with `environment.user.language` falling back to `navigator.language`. Strings live in the activity's own `locales/<lang>.json` (flat key → string, `{{var}}` placeholders); `en.json` is the source.
- **Journal/collaboration**: load with `activity.getDatastoreObject().loadAsText(cb)` when `environment.objectId` is set; shared activities use `environment.sharedId` + `activity.getPresenceObject(...)` and a `PresencePalette` on `#network-button`.
- **Metadata**: `activity/activity.info` (`name`, `activity_version`, `bundle_id`, `exec = sugar-activity-web`, `icon = activity-icon`), plus `setup.py` and `package.json`. The `bundle_id` must match the `id` in `activities.json`.

### Registering activities
`activities.json` lists the activities shipped by the app (id, name, version, directory, icon, favorite). It is used only by the desktop/mobile app; the web app discovers activities dynamically via the server's `/api/activities`. Adding or removing an activity requires editing this file (and bumping `version` on activity updates).

### Localization
Core strings are in `locales/<lang>.json`; each activity has its own `locales/`. `en.json` is the reference — Weblate manages translations (commits like "Translated using Weblate"), so edit `en.json` and let other languages flow from there rather than hand-editing them.

## Conventions

- Indentation is tabs; match the surrounding file's style.
- `master` is the stable/released branch; development happens on `dev` (PRs target `dev`). Pushes to `dev` auto-deploy to dev.sugarizer.org.

## Git strategy (fork workflow)

Remotes: `origin` = upstream `llaske/sugarizer`; `tonigi` = the fork `tonigi/sugarizer`. Goals: track upstream, develop features in isolation, and build a binary containing all of them.

| Branch | Role | Rule |
|---|---|---|
| `dev`, `master` | mirrors of `origin/dev`, `origin/master` | never commit; update only with `git merge --ff-only origin/<branch>` |
| `feat/<name>`, `fix/<name>` | one feature or fix each, branched from `dev`, pushed to `tonigi` | PR-able upstream (target `dev`); delete once upstream merges it |
| `disposable-build-branch-dev` | `dev` + every feature branch merged | **never commit here**; regenerated by script; the Electron CI workflow builds it |

- **Track upstream:** `git fetch origin && git switch dev && git merge --ff-only origin/dev`, then `git rebase dev` on each feature branch (merge `dev` instead if a PR is already open).
- **Add a feature:** `git switch -c feat/foo dev`, commit, `git push -u tonigi feat/foo`. Add `feat/foo` to `FEATURES` in `scripts/make-build-branch.sh`.
- **Build with everything / package / deploy:** see `DEPLOY.md`. The build branch lives in the git-ignored worktree `.build/branch`, rebuilt by `scripts/make-build-branch.sh`; fixes always go to the feature branch.
- `scripts/` and `.github/workflows/electron-build.yml` live on `feat/ci-electron-build`. Other worktree: `.claude/worktrees/connect4` holds `feat/connect4`.
