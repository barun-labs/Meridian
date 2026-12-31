# Meridian

A desktop shell for [Omarchy](https://omarchy.org) that lives by the sun. It runs on Omarchy's own bar and adds a sky line, a day panel across time zones, a control centre, a launcher, a load panel, icon packs and 156 settings. Version 4.0.0, made on Omarchy 4.6.3 with Hyprland 0.57.

## What's new in 4.0

Press **Super+Shift+I** to start. Changes appear immediately. **Ctrl+Z** undoes an edit, **Ctrl+Shift+Z** or **Ctrl+Y** redoes it, and **Changed** lists your overrides. Search within that list to narrow it down. The bar layout has its own history.

| Where | What to try |
|---|---|
| Sky studio | Drag through the day or jump to sunset. Choose one of six palettes, then tune each of the five colours. Try the sea, hills, peaks or an open horizon. The preview clock stays local to the editor. |
| Colour and glass | Let the accent follow the sky or switch between your own colours at sunrise and sunset. |
| Looks | Combine just the parts you want from 12 built-in looks and up to 24 saved ones. For example, keep **Sky** selected by itself and try **Tide**. Sky includes the sky line. Style covers colour, glass, type, logo and icons. |
| Workspaces and title | Enter comma-separated names such as `Code, Web, , Music`. An empty position keeps its usual label. Each monitor uses the same ten slots. |
| Clock | Set independent time and date colours, a middle-click action and a custom Qt date pattern such as `dddd · d MMMM`. Clear the pattern to use the preset again. |
| Launcher | Reorder pins, pick how the remaining grid fills, set row height, hide descriptions or disable wrapping. Choose **By source** and drag the sources into your preferred order. Turn off **Remember launches** to ignore existing history and stop adding to it. |

**Super+Space** opens without animation by default. Turn off **Open and close instantly** to follow the panel animation settings. The arrows keep the selection through window title changes and late menu results. Keep moving down to see more results, up to 24 regular matches.

- Press **Ctrl+D** or right-click an app to pin or unpin it. Pins stay in order even when an app is temporarily unavailable.
- Type **~** to browse looks, or **~tide** to find one. Press Enter to apply the parts selected in Looks. This shortcut uses the **Panels and settings** search source.
- To bind a look to a key, run `omarchy-shell meridian.looks list` for its ID. Add a command like `omarchy-shell meridian.looks apply stock/tide` under **Shortcuts**. Quote IDs with spaces, for example `'own/After hours'`.
- Your version 3 settings, cities, shortcuts, app icons and saved looks stay in the same file. Applying a look leaves your pins, labels, personal shortcuts, cities and bar layout in place.

## What is here

| Path | What it is | Where it is installed |
|---|---|---|
| `lun.meridian/` | the shell itself, an Omarchy plugin | `~/.config/omarchy/plugins/lun.meridian/` |
| `desktop/desktop-shell` | switches between Omarchy, Omacale and Meridian, and rolls back when one does not come up | `~/.local/bin/desktop-shell` |
| `desktop/hypr/shell_mode.lua` | tells Hyprland which desktop is active | `~/.config/hypr/shell_mode.lua` |
| `desktop/hooks/desktop-shell-check.hook` | checks the desktops after an Omarchy update | `~/.config/omarchy/hooks/post-update.d/` |
| `desktop/lab/` | a sandboxed copy of the desktop to test in, with its checks | `~/.local/share/desktop-shell/lab/`, or run it from here |
| `desktop/test_desktop_shell.py` | tests for `desktop-shell` | `~/.local/share/desktop-shell/` |

Your personal settings live in `~/.config/omarchy/meridian.json`.

## Install

Copy each part to the place named above. Then add this to `~/.config/hypr/bindings.lua`:

```lua
if require("hypr.shell_mode").meridian then
  pcall(dofile, os.getenv("HOME") .. "/.config/omarchy/plugins/lun.meridian/keys.lua")
end
```

and this to `~/.config/hypr/looknfeel.lua`:

```lua
if require("hypr.shell_mode").meridian then
  pcall(dofile, os.getenv("HOME") .. "/.config/omarchy/plugins/lun.meridian/meridian.lua")
end
```

Switch to it with `desktop-shell meridian`, and back with `desktop-shell omarchy`.

## Keys

| Key | Opens |
|---|---|
| Super+Space | launcher |
| Super+D | day panel |
| Super+N | control centre |
| Super+U | load panel |
| Super+Shift+I | settings |
| Super+Alt+Space | Omarchy's menu |

All of them can be changed in the settings.

## Change it

Files here are a copy. The desktop runs the installed plugin, so a change here shows only after it is copied over and the shell is restarted with `omarchy restart shell`.

```bash
node --test lun.meridian/model_test.js    # the logic
DESKTOP_SHELL="$PWD/desktop/desktop-shell" python3 desktop/test_desktop_shell.py
omarchy plugin validate lun.meridian      # the manifest
node desktop/lab/model-bench.js          # JS timings, accepts a plugin path
desktop/lab/lab up lun.meridian           # this copy, in the sandbox
desktop/lab/bench.py panel main logo+space 800,250,310,150 12
desktop/lab/navigation.sh                # arrow keys while a window title changes
desktop/lab/lab shot desktop/lab/shots/now.png
desktop/lab/lab down
```

`desktop/lab/lab` without arguments lists what else it does. A setting is one entry in `SHAPE` in `lun.meridian/model/Settings.js`, with its words in `lun.meridian/i18n/en.json`. Run `node lun.meridian/state/build.js` after changing the catalogue. Rebuild the compiled shaders with `bash lun.meridian/sky/build.sh` after editing their source.

## Licences

Meridian is under the MIT licence, see `LICENSE`.

The bundled fonts and icons keep their own. `lun.meridian/signs/LICENSES.txt` and `lun.meridian/type/OFL-*.txt` say what comes from where, and the full texts are in `LICENSES/`. The logos of programs are the marks of their makers.

The city list (`lun.meridian/data/cities.txt`) is made from [GeoNames](https://www.geonames.org), CC BY 4.0, shortened to larger cities. The names in `lun.meridian/data/signs.txt` come from [Nerd Fonts](https://www.nerdfonts.com).
