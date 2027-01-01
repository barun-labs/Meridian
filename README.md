# Meridian

A desktop shell for [Omarchy](https://omarchy.org) that lives by the sun. Meridian 5.0.0 runs on Omarchy’s bar and adds a customizable Day panel, a control centre, a launcher, a load panel, icon packs and a sky studio. Made on Omarchy 4.6.3 with Hyprland 0.57.

## What's new in 5.0

Press **Super+D → Replace calendar** to put a focus timer, app pins, media, performance graphs, a meeting finder, daylight, audio levels or a countdown in that space. **Customize** opens the full editor. Upgrading keeps your bar, shortcuts, icon choices and saved looks. Classic is the default Day layout.

| Where | What to try |
|---|---|
| Super+D → Customize | Choose Classic, Focus, World clocks, Monitor, Soundcheck, Daylight or Minimal. Toggle or drag cards, set full-width cards, move the column split, resize the sky, or hide it. Save up to 16 personal layouts. Optional automatic switching uses built-in layouts at sunrise and sunset or your chosen local hours. |
| Day → Pin a widget to the bar | Choose a widget and a bar section. If it’s already on the bar, go straight to editing it. |
| Super+Shift+I → Bar → What it holds | Preview Writer, Studio, World, System or Rail before applying. Select a widget to change its shape, fill, padding, outline and spacing. Third-party widgets keep their settings. |
| Bar → Shape and ground | Choose an edge. Override clock format, density, title width and widget visibility for a connected display. |
| Super+N → Customize | Try one of four layouts. Reorder sliders and switches. Change their size, spacing and labels. Open Sound and star up to two outputs for quick switching. When multiple players are present, click the player name to cycle them or right-click for automatic selection. |
| Super+U | Freeze a snapshot, then resume live readings. Use the gear to change the chart type, height, history length, temperature units and alert threshold. |
| Settings → Volume pop-up | Preview vertical, horizontal or numeric feedback without changing the device level. |
| Settings → Icons | **Use app icons** clears the pack override and keeps per-app choices. **Uninstall an icon pack** lists supported packages with verified ownership. Check the package and affected variants before confirming. The package manager checks dependencies and asks before removal. Local themes are left alone. |
| Settings → Looks | Copy selected visual settings and preview a clipboard import before applying. The portable format excludes paths, commands, device IDs, shortcuts and private labels. |

Click the value beside a slider to enter an exact number. Shift+Arrow takes a larger step. Star a setting for quick access. Ctrl+Z reverses a completed slider drag in one step.

**Super+Space** accepts `day focus`, `day minimal`, `day classic`, `focus 25`, `pause focus`, `resume focus`, `end focus`, `break`, `edit clock`, `presentation` and `restore app icons`. Keep **Panels and settings** enabled as a search source. A running timer uses the same deadline across the bar, Day and launcher. It saves transitions in `~/.config/omarchy/meridian-focus.json` and survives shell restarts.

On the Day timeline, use Left and Right to scrub, Enter to copy city times, and Up and Down to turn months. Shift+Down enters the panel controls. The meeting finder searches the remainder of today using current city offsets and a shared weekday work schedule. Check the times separately on daylight-saving change days.

For scripts, use `omarchy-shell meridian.layouts list`, `omarchy-shell meridian.layouts apply stock/focus` or `omarchy-shell meridian.focus state`.

## Settings and launcher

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
bash desktop/lab/icons.sh                 # fake package database
bash desktop/lab/layouts.sh               # layouts and timer in a running test desktop
desktop/lab/lab shot desktop/lab/shots/now.png
desktop/lab/lab down
```

`desktop/lab/lab` without arguments lists what else it does. A setting is one entry in `SHAPE` in `lun.meridian/model/Settings.js`, with its words in `lun.meridian/i18n/en.json`. Run `node lun.meridian/state/build.js` after changing the catalogue. Rebuild the compiled shaders with `bash lun.meridian/sky/build.sh` after editing their source.

## Licences

Meridian is under the MIT licence, see `LICENSE`.

The bundled fonts and icons keep their own. `lun.meridian/signs/LICENSES.txt` and `lun.meridian/type/OFL-*.txt` say what comes from where, and the full texts are in `LICENSES/`. The logos of programs are the marks of their makers.

The city list (`lun.meridian/data/cities.txt`) is made from [GeoNames](https://www.geonames.org), CC BY 4.0, shortened to larger cities. The names in `lun.meridian/data/signs.txt` come from [Nerd Fonts](https://www.nerdfonts.com).
