# dotfiles

Config, Claude Code setup, and notes for a WSL box and NixOS laptops. This repo holds the files;
[WiseOS](https://github.com/tjwise99/WiseOS) holds the Nix that installs every tool and makes every
link. Home Manager links each tracked file into place with an out-of-store symlink, so the deployed
file *is* the repo file and the two can never drift.

## Bootstrap

Clone it, then switch WiseOS. The links appear on the switch:

```sh
git clone git@github.com:tjwise99/dotfiles.git ~/dotfiles
```

A laptop then runs `sudo nixos-rebuild switch --flake ~/code/WiseOS`; the WSL box runs
`home-manager switch -b hm-backup --flake ~/code/WiseOS#wsl`. What each link points at, and what
else a switch installs, is declared in WiseOS' `home/wise.nix` and the host modules beside it, not
here.

Bringing up a WSL box has prerequisites that live on the Windows side and a first-run order that
matters: [`BOOTSTRAP-WSL.md`](BOOTSTRAP-WSL.md), which also covers the always-on Claude lead
session.

## Layout

| Path | Contents |
| --- | --- |
| `shell/`, `zsh/`, `git/`, `gh/` | Shell and tool config |
| `nvim/` | NvChad-based Neovim config, vendored from upstream |
| `claude/` | `CLAUDE.md`, agents, skills, commands |
| `notes/` | `lessons/`, `PROJECT_PLAYBOOK.md` |
| `local/` | Gitignored. Keys and machine-specific config |

## local/

Secrets and anything that differs per machine live in `local/`, which is never tracked. Keys are
cheap to regenerate, so they are deliberately not synced — a fresh switch gives you a working
environment with the credentials left to fill in.

## Neovim

`nvim/` is linked whole to `~/.config/nvim`, on every host — it is a TUI, so it runs the same over
ssh and under WSL. It is an [NvChad](https://nvchad.com) v2.5 config, vendored from a friend's public
dotfiles rather than written here, with the AI stack removed: `copilot.lua` and `codecompanion.nvim`
both need a GitHub Copilot subscription this account does not have, and a plugin that fails auth on
every startup is worse than an absent one. `nvim/lua/configs/blink.lua` lost its `codecompanion`
completion source with them.

Pinned to Neovim v0.11.3 rather than current stable. Two separate reasons, and only the first is a
hard floor: the config drives LSP through `vim.lsp.config` / `vim.lsp.enable`, which do not exist
before 0.11, and `nvim/lazy-lock.json` is the plugin set this config was actually observed working
against, locked while upstream was on 0.11. Moving to 0.12 means moving both together.

`lazy-lock.json` is the pin, and it is tracked. `:Lazy restore` puts the tree back on it; `:Lazy
update` moves it, and the changed lock file is the commit. Plugin code itself lives in
`~/.local/share/nvim` and is not tracked — nothing lazy.nvim writes lands back in this repo except
that one file.

Two things do not install themselves on first launch:

| Step | Command | Notes |
| --- | --- | --- |
| Plugins | `:Lazy restore` | Bootstraps itself; treesitter compiles its 34 parsers on the first start |
| LSP, formatters, debuggers | `:MasonToolsInstallSync` | 40 tools, and the slowest step by a wide margin |

Mason pulls its tools in over the runtimes Home Manager installs (node, go, python).

The clangd config is upstream's and is left as-is. It only attaches inside a project holding a
`.clangd-docker` marker, so on a host with no such project it is inert rather than wrong.

Glyphs need a Nerd Font. NixOS installs the font; under WSL the
font belongs to the Windows terminal emulator, so it is not a package this repo can declare.

## Shells

zsh is the login shell on both hosts, and `zsh/zshrc` is deployed on both. It sources its prompt and
plugins from `~/.local/share/zsh/plugins/`, which Home Manager fills from nixpkgs (WiseOS'
`home/wise.nix`; `zsh-completions` is the site-functions directory), rather than from `/usr/share` —
Ubuntu names them differently and puts them elsewhere than NixOS, and sourcing by distro path would
make the file behave according to which machine it landed on.

`zsh/zshrc` also carries the shell behaviour a distro's stock zsh config would otherwise supply —
the bindings for keys zsh leaves unbound (Home, End, Delete, page keys, word-wise motion), `WORDCHARS`, the
completion styles and the history options. None of it is plugin config, and all of it was invisible
while a distro package supplied it: only the laptop had any of it, and dropping the package would
silently take it away. `HISTFILE` stays at `~/.zhistory` because the history is already there, and
pointing elsewhere strands it rather than losing it, which is harder to notice.

The keymap is vi. `edit-command-line` on `v` is the reason — it opens the line under construction in
`$EDITOR` and runs what comes back — with text objects and `surround` bound so `ci"` and `cs'"`
behave as they do in vim. Every binding for a named key is installed in `viins` and `vicmd` both,
and insert mode keeps `^A ^E ^W ^U ^K ^R` and a working backspace, so no existing habit has to be
unlearned before normal mode is worth reaching for. `KEYTIMEOUT=1` is what makes Escape respond
immediately; the escape sequences that would otherwise be lost to it are bound explicitly rather
than resolved by timing. The mode itself is reported by the `vi_mode` segment in `~/.p10k.zsh` and
by the cursor, which is a block in normal mode and a beam in insert.

The shell config is split by *when zsh reads it*, not by what it configures, because zsh reads two
different files for two different kinds of shell:

| File | Read by | Holds |
| --- | --- | --- |
| `shell/env.sh` | `~/.zshenv` — **every** zsh — and `~/.profile` | mise PATH, askpass, `gh` auth, `EDITOR` |
| `shell/interactive.sh` | `~/.zshrc` — interactive only | aliases, the `ranger` wrapper, sync health |

`~/.zshrc` is not read by `ssh host <command>` or by a zsh script, so environment placed there
reaches neither: before `~/.zshenv` existed, `env -i zsh -c 'command -v rg'` found nothing, because
the toolchain's PATH was set up in a file those callers never open. The split is what fixes
that, and it has to be a split rather than a move — a non-interactive shell's stdout **is** the
command's output, so the sync-health banner printed from `~/.zshenv` prepends itself to the data every `ssh host cat
…` returns. Both halves stay POSIX sh, because greetd sources `~/.profile` with `/bin/sh` before it
starts the session.

Every block in `env.sh` is guarded on the capability it needs rather than on the host name, which is
what lets both files be byte-identical on the two machines.

`zsh/zshrc.x` is the part that needs a graphical session. WiseOS' `home/graphical-session.nix` links it to `~/.config/zsh/x.zsh` on every graphical host, and `zsh/zshrc`
sources it if it is there, so the WSL box runs the same zshrc and simply never finds it.

Bash is not configured by this repo. zsh is the login shell everywhere, `~/.zshenv` covers the
non-interactive callers `~/.bashrc` was once kept for, and the scripts here with a `bash` shebang
use it as a language — a non-interactive bash reads no rc file, so they never wanted one.

Host-specific aliases — anything naming a real host, account or disk — go in `local/zshrc.local`,
which `zsh/zshrc` sources if present. This repo is public and pushes itself every 20 minutes.

## gh

Only `gh/config.yml` is tracked. `hosts.yml` sits beside it holding the account and OAuth token and
is gitignored; the token itself lives in the system keyring and is cheap to reissue with
`gh auth login`, so it is not worth syncing.

`gh config set` rewrites the file in place through the symlink. It preserves comments attached to a
key but drops anything above the first one, so notes about the file belong here — not in its header, where the next write will eat them.

## Sync

`tools/sync.sh` commits local changes, rebases onto `origin/main`, and pushes — skipping the commit
entirely when nothing changed. A systemd user timer runs it every 20 minutes (`Persistent=true`, so
a laptop that was closed catches up on boot), and a Claude Code `SessionEnd` hook runs it when a
session finishes.

It never resolves a conflict. Tracked files are symlinked into `$HOME`, so a bad merge would rewrite
live shell config rather than a repo copy; on conflict it aborts and leaves the tree untouched.

Two signals reach the next shell through `shell/interactive.sh`, because they fail differently. Failures
write `~/.dotfiles-sync-failed`. Every run, successful or not, touches `~/.dotfiles-sync-stamp`, and
its absence or age is the only thing that can describe a host where the timer never fires at all —
that host writes no failure marker precisely because nothing runs to write one, so a report built on
the marker alone calls it healthy. A sync that stops silently is worse than no sync, because you
would believe you were backed up.

WSL is where that case is real: it boots without systemd unless `/etc/wsl.conf` contains
`[boot]\nsystemd=true` and the distro has been restarted with `wsl --shutdown`. Until then nothing
runs the timer there and the `SessionEnd` hook is the only thing backing the repo up.

The timer and its service are declared in WiseOS' `home/wise.nix` and managed by Home Manager.
