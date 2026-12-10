# Guidelines for new activities

Reference for implementing a new Sugarizer activity so that it looks and behaves like the existing ones. Read `docs/tutorial.md` for the step-by-step walkthrough; this file collects the conventions and the design rules the tutorial does not state.

The audience is children aged roughly 5 to 12, often on cheap tablets or old laptops with a touchpad. Design every interaction for a small hand, an imprecise pointer and a child who may not read well yet.

## Interaction rules

### Be modeless

The same tap on the same object always does the same thing. Avoid modes such as "draw mode / erase mode / move mode" selected in the toolbar and then silently changing what a tap on the canvas means; a child who forgets which mode is active gets surprising results and cannot tell why.

- Put actions on the objects themselves (tap a piece to rotate it, drag it to move it, drop it on the bin to delete it) instead of choosing a tool first.
- Give each action its own button that acts immediately ("new puzzle", "clear", "undo") rather than a button that arms a later action.
- When a setting genuinely changes behaviour (difficulty, number base), keep it visible at all times as a palette or radio group whose current value is shown in the toolbar icon, and apply it to the next round rather than mid-gesture.
- No hidden states: anything that affects what the next tap does must be visible on screen.

### No toggle buttons

A toggle button is a single button whose state flips each time it is pressed, shown only by a highlight (the `.active` class). Do not use them. The child has to remember or decode the current state, a double tap silently undoes the action, and the highlight is hard to see on the dark toolbar.

Existing example of the pattern to avoid: the "Write time", "Write date" and "Write seconds" buttons in `activities/Clock.activity/js/activity.js:1289-1315` (`this.classList.toggle('active')`). 3DVolume does the same at `activities/3DVolume.activity/js/activity.js:111` and following.

First ask whether the option is needed at all (see modeless above). If it is, use instead, in order of preference:

1. A radio group: one button per state, exactly one active. Use `sugar-web/graphics/radiobuttonsgroup` (`new radioButtonsGroup.RadioButtonsGroup([btnA, btnB])`); Clock uses it correctly for the simple/nice face at `Clock.activity/js/activity.js:1285`. For an on/off option this means two buttons with distinct icons ("show seconds" and "hide seconds").
2. A palette (`sugar-web/graphics/palette` or `menupalette`) listing the choices with icons and labels, closing on selection.
3. A button whose icon changes to show the action it will perform next, as play/pause does, when the two states are obvious to a child.

### No dexterity required

Every action must be reachable with single taps on large targets. Concretely:

- No double-click, long-press, right-click (`contextmenu`) or hover-only feedback. Touch screens have no hover and long-press triggers the OS menu on tablets.
- No keyboard-only actions. Shortcuts are fine as extras; every function needs a button.
- No precise dragging. If an object must be moved, snap it to a grid or slot, accept drops anywhere near the target, and offer a tap-to-select then tap-to-place alternative.
- No timing-critical input (tap within 300 ms, hold for 2 s) unless timing is the point of the game, and then provide an easier level.
- No multi-touch gestures (pinch, two-finger rotate) as the only way to do something; add zoom or rotate buttons.
- No sliders where a few discrete choices suffice. Use buttons for 2-5 values. If a slider is needed, use the sugar-web styled `input[type=range]` and add `-`/`+` buttons next to it.
- Hit targets at least 44x44 px; toolbar buttons are already 47 px. Canvas pieces should be at least as large, with spacing between them so a near miss does not hit the neighbour.
- Respond to the first tap. Do not ask for confirmation except before destroying the child's work.
- Use pointer events (`pointerdown`/`pointermove`/`pointerup`) so mouse, touch and pen share one code path. Older activities register both `mousedown` and `touchstart` (22 do); do not copy that duplication.

### Readability

- Assume the child may not read. Every toolbar button is an icon; text labels belong in `title` (tooltip) and in the help tutorial.
- Feedback for right/wrong uses colour, an icon or animation, and a short localized message, never text alone.
- Keep text in the canvas large (at least 16 px, larger for primary content).

## Look and feel

The visual base comes from `lib/sugar-web/graphics/css/sugar.less` (compiled to `sugar-96dpi.css`; the 200dpi variant is for the XO-1 screen). It implements the Sugar Human Interface Guidelines. Do not restyle these basics.

| Element | Value |
|---|---|
| Grid unit (subcell) | 11 px; cell = 55 px |
| Toolbar | `#main-toolbar.toolbar`, 55 px high, background `#282828`, white icons |
| Tool button | `.toolbutton`, 47x47 px, icon as `background-image`, hover black, active/pressed `#808080`, radius 5.5 px |
| Canvas | `#canvas`, absolutely positioned below the toolbar (`top: 55px`), default background `#C0C0C0` |
| Text field | background `#E5E5E5` |
| Separator | `<hr>` inside the toolbar |
| Font | `sans-serif`, 10 pt base |

Content colours:

- Use the user's XO colours (`activity.getXOColor` or `environment.user.colorvalue`, giving `{stroke, fill}`) for the child's own objects: their pieces, avatar, cursor. In shared activities each participant appears in their own colours.
- Many activities replace the grey canvas with white (`Abacus.activity/index.html:23`). Either is fine; pick one and use flat colours, no gradients or textures behind content.
- Icons are SVG, white stroke on transparent for the toolbar, kept in the activity's `icons/` folder and referenced from `css/activity.css`:

  ```css
  #main-toolbar #add-button { background-image: url(../icons/add.svg); }
  ```

  The standard Sugar icon set lives in the sugar-artwork repository; copy icons from existing activities before drawing new ones so the same action has the same icon everywhere.

### Toolbar layout

```html
<div id="main-toolbar" class="toolbar">
  <button class="toolbutton" id="activity-button" title="My Activity"></button>
  <button class="toolbutton" id="network-button" title="Network"></button>   <!-- only if shareable -->
  <hr>
  <!-- activity-specific buttons, grouped, groups separated by <hr> -->
  <button class="toolbutton pull-right" id="stop-button" title="Stop"></button>
  <button class="toolbutton pull-right" id="help-button" title="Tutorial"></button>
</div>
<div id="canvas">
  ...
</div>
```

- Left side: activity button first, then network (21 activities have it), then the activity's own tools.
- Right side, written in this order so that `float: right` displays help | stop, with stop at the far right.
- Buttons that open a palette get the `invoker` class implicitly through `palette.Palette`; the small down-arrow emblem is added by CSS.
- Keep the toolbar short enough for a 1024 px wide tablet. On narrow screens hide the least-used buttons with a media query (Memorize hides `#help-button` below 676 px, `Memorize.activity/css/activity.css:155`) or move them into a palette. Never let the toolbar wrap onto a second line.

### Fullscreen

Do not add a fullscreen button. About 40 existing activities have one (`#fullscreen-button` hides the toolbar, a floating `#unfullscreen-button` brings it back, e.g. `Abacus.activity/js/activity.js:52-64`), but children find it confusing: the toolbar, including Stop, disappears, and the small way back is easy to miss. Size the canvas to use the space below the toolbar instead, and recompute the layout on `window` `resize`.

### Responsiveness

- The viewport meta from the template disables zoom; layout must fit the window. Size the drawing area from `window.innerWidth`/`innerHeight` minus the 55 px toolbar.
- Test at 1200x900 (XO), 1024x768 (tablet landscape), 768x1024 (portrait) and around 360 px wide (phone).

### Messages and dialogs

- Short notifications: `humane.js` (`humane.log(text)`), used by 19 activities, for "player joined", "saved", "you won".
- Modal choices: `picoModal.js` (bundled in the template) or a palette. Keep modals rare and dismissable with one tap.
- Never use `alert()`/`confirm()`; they block the shell and look foreign.

## Lifecycle checklist

### Files

1. Copy `activities/ActivityTemplate/VanillaJS` (or `VueJS`) to `activities/<Name>.activity/`. The template carries its own `lib/` with sugar-web, require.js, i18next and `l10n.js`; every activity has its own copy.
2. `activity/activity.info`: set `name` and `bundle_id = org.sugarlabs.<Name>`; leave `exec` and `icon` as they are.
3. `activity/activity-icon.svg`: 55x55, a DOCTYPE declaring `<!ENTITY stroke_color "#010101">` and `<!ENTITY fill_color "#FFFFFF">`, and every fill/stroke written as `&fill_color;` / `&stroke_color;` (inside `style=` write `fill:&fill_color;;`). The shell recolours it with the user's colours (`js/components/icon.js:269-286`).
4. Add one line to `activities.json`; `id` equals `bundle_id`:
   ```json
   {"id": "org.sugarlabs.Name", "name": "Name", "version": 1, "directory": "activities/Name.activity", "icon": "activity/activity-icon.svg", "favorite": true, "activityId": null}
   ```
   Bump `version` when name, directory or icon change; the shell only refreshes them on a version change (`js/modules/activities.js:51-56`).
5. Add the key `TutoActivity<Name>activity` to every root `locales/*.json` (home-view tutorial, `js/modules/tutorial.js:198-203`).
6. `CHANGELOG.md`: `- <Name> activity` under `## [Unreleased]` / `### Added`. Add the author to `docs/credits.md`.

### Code

- Boot: `index.html` -> `lib/require.js` with `data-main="js/loader"` -> `js/activity.js` calling `activity.setup()` inside `requirejs(['domReady!'], ...)`.
- State persistence: do not implement Journal save/restore, `localStorage`, server storage or any other backend persistence unless the task asks for it. Keep state in memory; the template's `activity.setup()` already handles the stop button and creates the Journal entry. When persistence is requested, use the patterns below.
- Load state from the Journal (only if persistence is requested):
  ```js
  env.getEnvironment(function (err, environment) {
    if (!environment.objectId) { /* new instance: defaults */ }
    else activity.getDatastoreObject().loadAsText(function (err, metadata, data) {
      var state = JSON.parse(data); ...
    });
  });
  ```
- Save on stop, by handling `activityStop` and calling `preventDefault()` (`Abacus.activity/js/activity.js:47`):
  ```js
  window.addEventListener('activityStop', function (e) {
    e.preventDefault();
    var ds = activity.getDatastoreObject();
    ds.setDataAsText(JSON.stringify(state));
    ds.save(function () { activity.close(); });
  });
  ```
  Without `preventDefault()` sugar-web also saves and closes on its own (bug seen in `ColorLab.activity/js/activity.js:1124`).
- When persisting, save everything needed to restore the screen exactly: level, selections, partially done work.
- Sharing (only if asked): presence palette on `#network-button`, `createSharedActivity` by the host, `onDataReceived` and `onSharedActivityUserChanged` on both sides; template in `Stickman.activity/js/activity.js:379-398, 735-752` and `docs/tutorial/VanillaJS/step6.md`. Decide explicitly which participant is host and which state is per-user; recent fixes (ColorLab, HumanBody) were all about shared state leaking between users.

### Localization

- Use i18next through `lib/l10n.js`: `locales/<lang>.json` with flat keys, `l10n.init(environment.user.language)`, wait for the window `localized` event, then `l10n.get(key)`.
- Provide at least `en`, `fr`, `es`, `pt`, `de`. Do not hard-code any user-visible string, including `title` attributes and canvas text; set titles in the `localized` handler or use `data-i18n` with `l10n.updateDocument()` (`3DVolume.activity/lib/l10n.js:72-85`).
- Do not use webL10n / `locale.ini` (legacy; see `docs/webL10n2i18n.md`).
- Leave room for longer translations (German, Portuguese) and right-to-left Arabic in any text boxes.

### Help tutorial

- `#help-button` plus IntroJs (`lib/intro.js`, `css/introjs.css`) and a `lib/tutorial.js` module; copy from `Stickman.activity/lib/tutorial.js`.
- One step per toolbar button and one or two for the canvas; first step without `element` introduces the activity. Skip steps whose element is hidden. All strings localized.

### Before submitting

- Run it inside the shell (open `index.html` at the repo root, launch from the home view), not only standalone, so the stop button and the activity icon colours are exercised.
- If persistence was implemented: stop, relaunch from the Journal, and check the state is restored.
- Try it with touch emulation at tablet size and at phone size.
- Switch the user language and check every string, tooltip and tutorial step.
- If shareable, test with two users on a local server.
- `npm run lint` for the shell; follow `CONTRIBUTING.md` (PR to `dev`, keep file indentation, tabs in most files).
