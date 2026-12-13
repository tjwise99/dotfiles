# Desktop theming

One palette, `palette.toml`, feeds waybar, dunst, rofi, alacritty and Sway's window borders.
`render.py` substitutes it into the templates, writes the outputs, reloads the consumers, and
copies the wallpaper for the greeter. WiseOS' `theme.service` runs it once per Sway session,
before waybar starts.

```
systemctl --user restart theme    # re-render after editing palette.toml or a template
```

That is the only entry point.

## One fixed palette

The colours are one Adwaita-dark palette, written down in `palette.toml` from the GTK theme Nix
pins. Nothing is read from a live source, so a change is an edit to that file plus a restart of
the unit. Rejected: reading a live source (pywal or the GTK theme), which needs a runtime
dependency for colours that never change; Stylix, which writes over the linked, live-edited
configs; a palette in Nix, which would need a switch for every colour edit.

## Layout

| Source — edit these | |
|---|---|
| `palette.toml` | every colour and metric, keyed by the `@key@` names the templates use |
| `render.py` | the whole theme step: templates, outputs, reload commands, greeter copy |
| `wallpaper.jpg` | the desktop wallpaper, and also shown by hyprlock and, as a copy, by the greeter |
| `dunstrc.tmpl` | notification styling |
| `sway-colors.tmpl` | window borders, included by `sway/config` |
| `waybar.jsonc.tmpl` | bar config; **holds the icon glyphs** |
| `waybar.css.tmpl` | bar styling |
| `rofi.rasi.tmpl` | launcher config **and** theme, one file |
| `alacritty.toml.tmpl` | terminal; **holds the fixed ANSI 16** |

| Generated — never hand-edit | rendered from | reloaded by |
|---|---|---|
| `~/.config/dunst/dunstrc` | `dunstrc.tmpl` | `dunstctl reload` |
| `~/.config/theme/sway-colors` | `sway-colors.tmpl` | `swaymsg reload` |
| `~/.config/waybar/config.jsonc` | `waybar.jsonc.tmpl` | `systemctl --user reload waybar.service` |
| `~/.config/waybar/style.css` | `waybar.css.tmpl` | the same reload |
| `~/.config/rofi/config.rasi` | `rofi.rasi.tmpl` | nothing; read at launch |
| `~/.config/alacritty/alacritty.toml` | `alacritty.toml.tmpl` | nothing; live reload |
| `$GREETER_WALLPAPER` | `wallpaper.jpg` | read by the greeter at its next start |

Each generated config carries a header saying so. Edits to them are lost on the next run.

A reload that fails because its consumer is not running yet (the unit runs before waybar) is
reported on stderr and ignored: the consumer reads the new files when it starts. A missing
greeter copy makes `render.py` exit nonzero after everything else is written.

## Changing the wallpaper

Replace `wallpaper.jpg` and restart the unit. The image is used as it is by Sway, hyprlock and the
greeter, so crop off any uniform edge first; colours come from `palette.toml` only.
`~/.config/theme` is a whole-directory link, so the new image is in place as soon as it is written
here.

## Adding a colour

Add the key to `palette.toml`, then use `@key@` in a template. `render.py` aborts if any
placeholder is left unsubstituted, so a missing key fails loudly rather than rendering a literal
`@key@` into the bar.

## The glyph hazard

`waybar.jsonc.tmpl` contains private-use-area characters — the Nerd Font icons. They live in two
ranges: `U+E000`–`U+F8FF` and `U+F0000`+ (Material Design). **Some editors and tooling strip them
silently.** A stripped glyph renders as nothing, produces no error in any log, and looks identical
to a working bar minus one icon.

`render.py` refuses to write the bar's config unless the rendered output contains exactly its
count in `EXPECTED_GLYPHS`. If you intentionally add or remove an icon, update that constant. To
check a file by hand:

```sh
python3 -c "
s=open('FILE').read()
print(sum(1 for c in s if 0xE000<=ord(c)<=0xF8FF)+sum(1 for c in s if 0xF0000<=ord(c)<=0xFFFFD))"
```

Glyph names can be resolved from the font with `fontTools`; the Material Design block interleaves
`_alert` and `_lock` variants, so consecutive codepoints are **not** consecutive signal levels.
Verify names rather than assuming ordering.

## The terminal

The ANSI 16 are GNOME's Adwaita terminal palette, `color0`–`color15` in `palette.toml`.

Rewriting the generated file re-colours **already-open windows**, but only because the template
writes `[general] live_config_reload = true` explicitly. The man page documents `true` as the
default; that default was **not** in effect here, and a rewrite left open windows on their old
palette until the key was set. Verified by A/B screenshot, not by reading the default. Do not
delete it as redundant.

A window still has to be **restarted once** to pick up a change to this key itself, since the
running process was launched under the old config.

## Constraints worth knowing

- `render.py` rejects any `@word@` left in a rendered file, so a template cannot carry pactl's
  `@DEFAULT_SINK@`; waybar's mute click names the sink through `pactl get-default-sink` instead.
- Rofi reads its config at launch. There is no rofi daemon to restart.
- **Rofi merges the generated theme over its own built-in default.** An element state given only a
  `text-color` keeps the *default* theme's light row background — the `*` block's
  `background-color: transparent` does not win, because a state selector is more specific. So
  every `element <row>.<state>` rule sets `background-color` explicitly, including the states drun
  uses for already-running apps (`.active`). Setting only the ones you can see in a screenshot
  leaves the rest to surface later, on a row you happened not to have.
