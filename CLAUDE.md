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

### New activities
Before creating or restyling an activity, read `docs/activity-guidelines.md`: look and feel, toolbar layout, interaction rules (modeless, no toggle buttons, no fullscreen button, no dexterity required), and the registration/localization/tutorial checklist. Do not add Journal or other backend state persistence unless asked.

### Registering activities
`activities.json` lists the activities shipped by the app (id, name, version, directory, icon, favorite). It is used only by the desktop/mobile app; the web app discovers activities dynamically via the server's `/api/activities`. Adding or removing an activity requires editing this file (and bumping `version` on activity updates).

### Localization
Core strings are in `locales/<lang>.json`; each activity has its own `locales/`. `en.json` is the reference — Weblate manages translations (commits like "Translated using Weblate"), so edit `en.json` and let other languages flow from there rather than hand-editing them.

## Conventions

- Indentation is tabs; match the surrounding file's style.
- `master` is the stable/released branch; development happens on `dev` (PRs target `dev`). Pushes to `dev` auto-deploy to dev.sugarizer.org.

## Git strategy (fork workflow)

Remotes: `origin` = upstream `llaske/sugarizer`; `tonigi` = the fork `tonigi/sugarizer`.

| Branch | Role | Rule |
|---|---|---|
| `dev`, `master` | mirrors of `origin/dev`, `origin/master` | never commit; update only with `git merge --ff-only origin/<branch>` |
| `feat/<name>`, `fix/<name>` | one feature or fix each, branched from `dev`, pushed to `tonigi` | PR-able upstream (target `dev`); no fork infrastructure in them; delete once upstream merges it |
| `toni-dev` | fork default branch: upstream `dev` + all feature branches + fork infrastructure (this file, `DEPLOY.md`, `scripts/`, CI, `docs/activity-guidelines.md`) | long-lived, never rebased or force-pushed; CI builds Electron packages from it |

- **Track upstream and integrate features:** on `toni-dev`, run `scripts/sync-toni-dev.sh [--push]`. It merges `origin/dev`, then each branch in its `FEATURES` list from `tonigi`.
- **Add a feature:** `git switch -c feat/foo dev`, commit, `git push -u tonigi feat/foo`, add `feat/foo` to `FEATURES` in `scripts/sync-toni-dev.sh` (commit that on `toni-dev`), run the sync.
- **Fixes to a feature** go on the feature branch, then sync again. Fork-only changes (docs, scripts, CI) are committed directly on `toni-dev`.
- **Keep feature branches fresh for PRs:** `git rebase dev` (or merge `dev` once a PR is open).
- Packaging and deployment: see `DEPLOY.md`.
