# Meridian

A desktop shell for [Omarchy](https://omarchy.org) that lives by the sun. It runs on Omarchy's own bar and adds a sky line under it, a day panel across time zones, a control centre, a launcher, a load panel, icon packs, and a settings panel with 130 settings. Version 3.0.0, made on Omarchy 4.6.3 with Hyprland 0.57.

## What is here

| Path | What it is | Where it is installed |
|---|---|---|
| `lun.meridian/` | the shell itself, an Omarchy plugin | `~/.config/omarchy/plugins/lun.meridian/` |
| `desktop/desktop-shell` | switches between Omarchy, Omacale and Meridian, and rolls back when one does not come up | `~/.local/bin/desktop-shell` |
| `desktop/hypr/shell_mode.lua` | tells Hyprland which desktop is active | `~/.config/hypr/shell_mode.lua` |
| `desktop/hooks/desktop-shell-check.hook` | checks the desktops after an Omarchy update | `~/.config/omarchy/hooks/post-update.d/` |
| `desktop/lab/` | a sandboxed copy of the desktop to test in, with its checks | `~/.local/share/desktop-shell/lab/`, or run it from here |
| `desktop/test_desktop_shell.py` | tests for `desktop-shell` | `~/.local/share/desktop-shell/` |

Your own settings are not here. They are in `~/.config/omarchy/meridian.json`.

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
omarchy plugin validate lun.meridian      # the manifest
desktop/lab/lab up lun.meridian           # this copy, in the sandbox
desktop/lab/lab shot desktop/lab/shots/now.png
desktop/lab/lab down
```

`desktop/lab/lab` without arguments lists what else it does. A setting is one entry in `SHAPE` in `lun.meridian/model/Settings.js`, with its words in `lun.meridian/i18n/en.json`.

## Licences

Meridian is under the MIT licence, see `LICENSE`.

The bundled fonts and icons keep their own. `lun.meridian/signs/LICENSES.txt` and `lun.meridian/type/OFL-*.txt` say what comes from where, and the full texts are in `LICENSES/`. The logos of programs are the marks of their makers.

The city list (`lun.meridian/data/cities.txt`) is made from [GeoNames](https://www.geonames.org), CC BY 4.0, shortened to larger cities. The names in `lun.meridian/data/signs.txt` come from [Nerd Fonts](https://www.nerdfonts.com).
