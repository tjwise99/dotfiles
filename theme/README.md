# Desktop theming

One source of truth for colours across waybar, dunst, rofi, alacritty and Sway's
window borders. `theme.sh <source>` resolves values from a live source, renders
every consumer from a template, and reloads them.

```
theme.sh gtk      # colours read from the active GTK theme
theme.sh pywal    # colours read from pywal's palette, ~/.cache/wal/colors.json
```

The choice is recorded in `${XDG_STATE_HOME:-~/.local/state}/theme/source`, and
`session.sh` re-applies it at every Sway start, defaulting to pywal. So a fresh
machine comes up themed without anyone running this by hand, and a `theme.sh
gtk` survives a logout rather than being reset to the default.

`gtk` needs PyGObject, a distro package bound to the system interpreter —
`python3` is uv's here and does not carry it. `theme.sh` picks an interpreter by
whether it can `import gi`, not by path, which differs per host. On NixOS that
is a wrapper carrying the introspection typelibs, declared in WiseOS.

## Layout

| Source — edit these | |
|---|---|
| `wallpaper.jpg` | what `session.sh` hands `wal -i`; the pywal palette derives from it |
| `resolve.py` | derives semantic values from a source |
| `render.py` | substitutes `@key@` placeholders, verifies output |
| `theme.sh` | resolve → render → reload |
| `dunstrc.tmpl` | notification styling |
| `sway-colors.tmpl` | window borders, included by `sway/config` |
| `waybar.jsonc.tmpl` | bar config; **holds the icon glyphs** |
| `waybar.css.tmpl` | bar styling |
| `rofi.rasi.tmpl` | launcher config **and** theme, one file |
| `alacritty.toml.tmpl` | terminal; **holds the fixed ANSI 16** |

| Generated — never hand-edit | rendered from |
|---|---|
| `~/.config/dunst/dunstrc` | `dunstrc.tmpl` |
| `~/.config/theme/sway-colors` | `sway-colors.tmpl` |
| `~/.config/waybar/config.jsonc` | `waybar.jsonc.tmpl` |
| `~/.config/waybar/style.css` | `waybar.css.tmpl` |
| `~/.config/rofi/config.rasi` | `rofi.rasi.tmpl` |
| `~/.config/alacritty/alacritty.toml` | `alacritty.toml.tmpl` |

Each generated file carries a header saying so. Edits to them are lost on the
next `theme.sh` run.

`~/.local/bin/theme.sh` is a symlink here, for PATH only.

## Changing the wallpaper

Replace `wallpaper.jpg`, then re-derive everything from it:

```sh
wal -i ~/.config/theme/wallpaper.jpg
theme.sh pywal
```

`~/.config/theme` is a whole-directory link, so the new image is in place as
soon as it is written here — no `./install`, and nothing for Nix to rebuild.
The second command is not optional: `wal` alone leaves waybar, dunst, rofi,
alacritty and the borders on the old palette.

Add the key to both `from_pywal()` and `from_gtk()` in `resolve.py`, then use
`@key@` in a template. `render.py` aborts if any placeholder is left
unsubstituted, so a key missing from one source fails loudly rather than
rendering a literal `@key@` into the bar.

## The shell can override the terminal

`~/.cache/wal/sequences` is OSC-4 escape codes that reprogram the palette of a
*running* terminal. `zshrc` used to `cat` it at every interactive start, which
overrode whatever the terminal had loaded from its own config a few milliseconds
earlier — so every shell came up in pywal gold no matter which source was
rendered. Nothing in the terminal's config or logs shows this; the config is
correct and the window is the wrong colour anyway.

That line was **not** vestigial. st compiles its colours in at build time, so it
could not follow a `wal` run without a recompile; the sequences were the only
thing making st track a wallpaper change. Removing them is right now that the
terminal is themed from this directory, but it costs that behaviour: **a new
wallpaper no longer reaches terminals on its own — run `theme.sh pywal` after
`wal -i`.** In exchange, that command re-colours *already-open* windows, which
the sequences never did (they only applied to newly-started shells).

Diagnostic tell: if `sh -c` renders correctly and the same terminal running an
interactive shell does not, suspect the shell, not the terminal.

## Derived colours

A pywal palette is image-derived and may contain no second dark surface — on a
monochrome wallpaper `color0` comes back byte-identical to `background`, and
every other entry is a saturated tint. A recessed element given such a value
disappears into the window rather than looking flat: the rofi input bar and the
unselected mode-switcher tabs both went invisible this way.

So `rofi_bg_alt` is **derived**, via `blend(bg, fg, 0.10)`, not read. Blending
toward the foreground rather than toward white keeps the result in the palette's
family and cannot invert: a dark background moves lighter, a light one moves
darker. The gtk source has a real second surface (`theme_base_color`) and reads
it directly.

## The terminal

The ANSI 16 come from the source, like every other colour: `pywal` reads
`color0`–`color15` straight out of `colors.json`. A GTK theme exposes no ANSI ramp, so
`from_gtk()` returns `ADWAITA_ANSI` — GNOME's terminal palette — and `from_pywal()`
uses the same list per-index for any entry the palette is missing.

**Know the trade.** A pywal palette is image-derived and often near-monochrome:
on the current wallpaper `color1`–`color6` are all golds, so red, green and blue
are mutually indistinguishable. Semantic colour is genuinely lost — a failing
test and a passing one print the same shade. That is a legitimate thing to want
for the aesthetic, but if syntax highlighting or diff colours start looking
broken, this is why, and the fix is to hardcode `ADWAITA_ANSI` in the template
rather than to go hunting in the terminal.

Rewriting the generated file re-colours **already-open windows**, so `theme.sh`
needs no reload step for the terminal — but only because the template writes
`[general] live_config_reload = true` explicitly. The man page documents `true`
as the default; that default was **not** in effect here, and a rewrite left open
windows on their old palette until the key was set. Verified by A/B screenshot,
not by reading the default. Do not delete it as redundant.

A window still has to be **restarted once** to pick up a change to this key
itself, since the running process was launched under the old config.

X apps under XWayland take their font DPI and hinting from `~/.Xresources`,
which `sway/config` merges at login. It is hand-written rather than rendered
here, since it is a display fact rather than a colour.

## Adding a source

Write a `from_x()` returning the same keys and register it in `SOURCES`.
Neither existing source stores hex: `pywal` reads the palette `wal` last
wrote, `gtk` queries the live GTK theme through `gi`. A source that snapshots
colours will silently go stale.

## The glyph hazard

`waybar.jsonc.tmpl` contains private-use-area characters — the Nerd Font
icons. They live in two ranges: `U+E000`–`U+F8FF` and `U+F0000`+ (Material
Design). **Some editors and tooling strip them silently.** A stripped glyph
renders as nothing, produces no error in any log, and looks identical to a
working bar minus one icon.

`render.py` refuses to write the bar's config unless the rendered output
contains exactly its count in `EXPECTED_GLYPHS`. If you intentionally add or remove an icon,
update that constant. To check a file by hand:

```sh
python3 -c "
s=open('FILE').read()
print(sum(1 for c in s if 0xE000<=ord(c)<=0xF8FF)+sum(1 for c in s if 0xF0000<=ord(c)<=0xFFFFD))"
```

Glyph names can be resolved from the font with `fontTools`; the Material Design
block interleaves `_alert` and `_lock` variants, so consecutive codepoints are
**not** consecutive signal levels. Verify names rather than assuming ordering.

## Constraints worth knowing

- **Sway runs `exec_always` on `reload`.** `theme.sh` reloads Sway (for
  `sway-colors`), so Sway starts `session.sh` with `exec`; with `exec_always`
  the two would call each other forever. `theme.sh` restarts waybar, matching
  it by command line since NixOS runs it as `.waybar-wrapped`.
- dunst re-reads its config through `dunstctl reload`.
- `render.py` rejects any `@word@` left in a rendered file, so a template
  cannot carry pactl's `@DEFAULT_SINK@`; waybar's mute click names the sink
  through `pactl get-default-sink` instead.
- Rofi reads its config at launch, so `theme.sh` does not reload it. There is no
  rofi daemon to restart.
- **Rofi merges the generated theme over its own built-in default.** An element
  state given only a `text-color` keeps the *default* theme's light row
  background — the `*` block's `background-color: transparent` does not win,
  because a state selector is more specific. So every `element <row>.<state>`
  rule sets `background-color` explicitly, including the states drun uses for
  already-running apps (`.active`). Setting only the ones you can see in a
  screenshot leaves the rest to surface later, on a row you happened not to have.

## Session daemons

`~/.config/sway/config` launches the notifiers with `exec_always`, each with its
own `pkill` guard so a reload replaces rather than stacks; `theme.sh` starts
waybar:

| | |
|---|---|
| `~/.config/sway/network-notify.sh` | `ip monitor` → `notify-send` |
| `~/.config/sway/battery-notify.sh` | `batsignal`, 20%/10%, no danger command |
