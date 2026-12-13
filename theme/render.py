#!/usr/bin/env python3
"""Render the theme: palette.toml and the templates in, configs out.

Substitution is a plain @key@ replacement, so glyph characters in the
templates are copied byte-for-byte. The bar's output is verified to
carry the expected glyph count and the render aborts if it does not --
a lost glyph renders as nothing and produces no error anywhere else.

Run by theme.service; `systemctl --user restart theme` is the only entry point.
Exits nonzero if the greeter copy could not be made.
"""
import os
import pathlib
import re
import subprocess
import sys
import tomllib

HOME = pathlib.Path.home()
THEME = HOME / ".config/theme"
EXPECTED_GLYPHS = {"config.jsonc": 34}

# (template, output, reload command run after all outputs are written)
RELOAD_SWAY = ["swaymsg", "reload"]
RELOAD_DUNST = ["dunstctl", "reload"]
RELOAD_WAYBAR = ["systemctl", "--user", "--no-block", "reload", "waybar.service"]
TARGETS = [
    ("dunstrc.tmpl", HOME / ".config/dunst/dunstrc", RELOAD_DUNST),
    ("rofi.rasi.tmpl", HOME / ".config/rofi/config.rasi", None),
    ("alacritty.toml.tmpl", HOME / ".config/alacritty/alacritty.toml", None),
    ("sway-colors.tmpl", THEME / "sway-colors", RELOAD_SWAY),
    ("waybar.jsonc.tmpl", HOME / ".config/waybar/config.jsonc", RELOAD_WAYBAR),
    ("waybar.css.tmpl", HOME / ".config/waybar/style.css", RELOAD_WAYBAR),
]

WALLPAPER = THEME / "wallpaper.jpg"


def glyphs(text):
    return sum(1 for c in text
               if 0xE000 <= ord(c) <= 0xF8FF or 0xF0000 <= ord(c) <= 0xFFFFD)


def render_outputs(values):
    for tmpl_name, dest, _ in TARGETS:
        rendered = (THEME / tmpl_name).read_text()
        for k, v in values.items():
            rendered = rendered.replace(f"@{k}@", str(v))

        left = re.findall(r"@\w+@", rendered)
        if left:
            sys.exit(f"{tmpl_name}: unresolved placeholders {sorted(set(left))}")

        if dest.name in EXPECTED_GLYPHS:
            got = glyphs(rendered)
            if got != EXPECTED_GLYPHS[dest.name]:
                sys.exit(f"{tmpl_name}: glyph count {got}, expected "
                         f"{EXPECTED_GLYPHS[dest.name]} -- refusing to write")

        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_text(rendered)
        print(f"  {dest}")


def reload_consumers():
    """Reload failures are expected while a consumer is not yet running."""
    seen = []
    for _, _, cmd in TARGETS:
        if cmd and cmd not in seen:
            seen.append(cmd)
    for cmd in seen:
        try:
            done = subprocess.run(cmd, capture_output=True, text=True)
            failed = done.returncode != 0
            detail = done.stderr.strip()
        except OSError as err:
            failed, detail = True, str(err)
        if failed:
            print(f"theme: {' '.join(cmd)} failed: {detail}", file=sys.stderr)


def greeter_wallpaper():
    """Copy the wallpaper where the greeter's own user can read it.

    Returns the list of failures.
    """
    greeter = os.environ.get("GREETER_WALLPAPER")
    if not greeter:
        return ["GREETER_WALLPAPER is not set"]
    try:
        subprocess.run(["install", "-m", "644", str(WALLPAPER), greeter],
                       check=True, capture_output=True, text=True)
    except (OSError, subprocess.CalledProcessError) as err:
        detail = getattr(err, "stderr", "") or err
        return [f"greeter copy failed: {str(detail).strip()}"]
    return []


def main():
    with open(THEME / "palette.toml", "rb") as f:
        values = tomllib.load(f)

    render_outputs(values)
    reload_consumers()
    failures = greeter_wallpaper()
    for msg in failures:
        print(f"theme: {msg}", file=sys.stderr)
    print(f"glyphs=ok values={len(values)}")
    sys.exit(1 if failures else 0)


if __name__ == "__main__":
    main()
