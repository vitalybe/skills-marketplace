---
name: obsidian-dev
description: "Create, change, debug or test the user's own Obsidian plugins from any folder: the source in ~/hq/obsidian-plugins, installing into the vault, and testing in the running app through the obsidian CLI. Use whenever the user wants a new Obsidian plugin, a change or fix to one, wants Obsidian to behave differently in a way that needs code, or asks how the plugin API works. These plugins are for local use only, not community submission. For reading or writing vault notes use the wiki skill instead."
argument-hint: "<what you want to build, change or know>"
allowed-tools: Bash(ls:*), Bash(cat:*), Bash(test:*), Bash(echo:*), Bash(rg:*), Bash(git -C $HOME/hq/obsidian-plugins status:*), Bash(git -C $HOME/hq/obsidian-plugins log:*), Bash(node test.js), Bash(node --check:*)
---

# obsidian-dev

Task: $ARGUMENTS

The sections up to "Setup" were injected when this skill was invoked, so do not re-read these sources.

## Plugin sources (~/hq/obsidian-plugins)

!`ls "$HOME/hq/obsidian-plugins"/* 2>&1; rg '"description"' $HOME/hq/obsidian-plugins/*/manifest.json 2>&1`

## Recent changes

!`git -C $HOME/hq/obsidian-plugins status --short . 2>&1; git -C $HOME/hq/obsidian-plugins log --oneline -5 . 2>&1`

## Plugins enabled in the vault

!`test -z "$OBSIDIAN_VAULT" && echo 'OBSIDIAN_VAULT is not set' || { cat "${OBSIDIAN_VAULT}"/.obsidian/community-plugins.json 2>&1; }`

## Setup

- Vault: `$OBSIDIAN_VAULT`. Installed copy: `$OBSIDIAN_VAULT/.obsidian/plugins/<id>/`. Never edit the installed copy.
- Source: `~/hq/obsidian-plugins/<id>/`, one folder per plugin: `main.js`, `manifest.json`, `styles.css`, `install.sh`, `test.js`.
- Plain CommonJS JavaScript. No TypeScript, bundler, npm packages, lint setup, LICENSE or release files. `require("obsidian")` and `require("@codemirror/view" | "@codemirror/state")` are provided by the app.
- Manifest: `id` follows the naming of the sibling plugins, `isDesktopOnly: true` unless it must run on the phone (community plugins and their settings sync there).
- `data.json` belongs to Obsidian. `install.sh` must not overwrite it.
- If `OBSIDIAN_VAULT` is unset, ask the user for the vault folder instead of guessing.

## Workflow

1. Read the existing plugin, or the closest one, before writing. Siblings show the local patterns for modals, settings tabs, editor extensions and Markdown rendering.
2. For a new plugin, copy `install.sh` from a sibling and change the id.
3. Keep logic that can be pure in its own function, export it as `module.exports.name`, and cover it in `test.js` with `assert`, stubbing `obsidian` through `Module._load` as the siblings do.
4. `node test.js && node --check main.js && ./install.sh`
5. Test in the running app (below).

For API signatures that are not certain, use the `ctx7` CLI (library "Obsidian developer docs", or CodeMirror).

## Testing in the running app

Pass `vault=<folder name of $OBSIDIAN_VAULT>` so the command hits the right vault, and wrap calls in `timeout 30`.

```bash
VAULT_NAME=$(basename "$OBSIDIAN_VAULT")
obsidian vault="$VAULT_NAME" eval code='(async()=>{await app.plugins.loadManifests();return 1})()'   # first install only
obsidian vault="$VAULT_NAME" plugin:enable id=<id>     # first install only
obsidian vault="$VAULT_NAME" plugin:reload id=<id>     # after every change
obsidian vault="$VAULT_NAME" command id=<id>:<command>
obsidian vault="$VAULT_NAME" dev:errors
obsidian vault="$VAULT_NAME" dev:console level=error
obsidian vault="$VAULT_NAME" dev:dom selector=<css> text
obsidian vault="$VAULT_NAME" dev:screenshot path=/tmp/shot.png
```

- A new plugin folder is "not found" until `loadManifests()` runs.
- When the window is hidden (`document.visibilityState`), `requestAnimationFrame` never runs, `scroll` events do not fire and screenshots are stale. Dispatch events from `eval`, and if the plugin draws in animation frames, swap in a `setTimeout` version for the test and restore it in `finally`. Say in the report that the look was not seen.
- If a test needs a note, create a temporary `zz-<id>-test.md`, then close its tab and delete it. The vault is auto-committed and synced.
- `dev:errors` keeps old errors. Check timestamps, or clear it first.

## API rules

**Lifecycle**
- Register through `this.addCommand`, `this.registerEvent`, `this.registerDomEvent`, `this.registerInterval`, `this.registerEditorExtension`, `this.registerMarkdownPostProcessor`, so unload cleans up.
- A CodeMirror `ViewPlugin` cleans up in `destroy()`: listeners, frames, DOM nodes, components.
- `MarkdownRenderer.render(app, md, el, sourcePath, component)` needs its own `new Component()` that you `load()` and later `unload()`, not the plugin instance.
- Do not keep view references on the plugin, and do not detach leaves in `onunload`.

**Files and editor**
- Active note: the Editor API. Other files: `vault.process()`. Frontmatter: `fileManager.processFrontMatter()`. Delete: `fileManager.trashFile()`.
- Look up with `vault.getFileByPath()`, run user-typed paths through `normalizePath()`, use `vault.configDir` instead of `.obsidian`.
- Check `instanceof TFile` / `TFolder` instead of casting.

**Views and rendering**
- Live Preview and Reading view only keep the content near the viewport in the DOM. Anything that depends on off-screen blocks has to work from the document text (`view.state.doc`, `view.lineBlockAt`), and CSS `position: sticky` on a block does not work.
- Live Preview is detected with `editorLivePreviewField`, the current file with `editorInfoField`. Reading view needs a post processor, separate from the editor extension.
- Build DOM with `createEl` / `createDiv`, never `innerHTML` with note content. For popout windows use `activeDocument` / `activeWindow`, and `el.instanceOf(T)`.
- Network: `requestUrl()`, not `fetch()`.

**UI**
- Styles go in `styles.css`, scoped to a plugin class, using Obsidian CSS variables. No `!important`.
- UI text in sentence case. No default hotkeys. Command ids and names do not repeat the plugin name.
- Settings: `PluginSettingTab` with `new Setting(...)`, persisted with `loadData` / `saveData`.
- Interactive elements are keyboard reachable and icon buttons have `aria-label`.

The API rules are condensed from [gapmiss/obsidian-plugin-skill](https://github.com/gapmiss/obsidian-plugin-skill) (MIT). Its submission, ESLint and Scorecard material does not apply here.
