# Bringing up a WSL box

The prerequisites that live on the Windows side, and the first-run order that
matters. Everything here was walked on Ubuntu 26.04; where a step exists because
something went wrong, the reason is written down rather than the fix alone.

## 1. Windows side, before anything in Linux

**systemd.** WSL boots without it unless told otherwise, and without it the sync
timer never fires. Check inside the distro:

```sh
systemctl --user show-environment >/dev/null 2>&1 && echo on || echo off
```

If off:

```sh
printf '[boot]\nsystemd=true\n' | sudo tee /etc/wsl.conf
```

then from **Windows**: `wsl --shutdown`, and reopen the distro. This is a real
reboot of the VM, not a shell restart. `systemd/enable-timer.sh` prints this
same hint if it finds no user systemd instance, rather than exiting quietly — a
host with no timer writes no failure marker either, so silence there would mean
both "backed up fine" and "has never backed up".

**A Nerd Font.** The prompt is powerlevel10k and draws with glyphs outside
normal Unicode. Without one the prompt renders as boxes. The font is installed
on the *Windows* side — Ubuntu's font packages do nothing for Windows Terminal.
Install JetBrainsMono Nerd Font from nerdfonts.com, then set it in Windows
Terminal → Settings → your Ubuntu profile → Appearance → Font face.

## 2. Pre-flight the package names

The apt column of `packages/manifest.yaml` is the only part of this repo that
can be wrong in a way no other host would show, so check it before installing:

```sh
apt-cache policy $(python3 packages/resolve.py --native)
```

Any entry showing `Candidate: (none)` is a wrong name. Fix the `apt:` value, or
mark it `unavailable` with the reason; do not delete the entry, because
`resolve.py` treats a missing column as an error precisely so a package cannot
vanish silently from one host. All current names resolve on 26.04.

## 3. Clone

There is no SSH key on a fresh machine, so clone over HTTPS:

```sh
git clone --recursive https://github.com/tjwise99/dotfiles.git ~/dotfiles
```

`--recursive` matters: the prompt and the five zsh plugins are submodules. If it
was missed, `git submodule update --init --recursive`.

## 4. Baseline first, then install

`resolve.py --verify` refuses to run with no baseline for this host rather than
running half of what it claims to, and `sync-packages.sh` is the first step of
the install. Write the baseline first — on a fresh image that is exactly the
right moment, since everything explicitly installed is genuinely pre-existing:

```sh
python3 packages/resolve.py --write-baseline
./install --packages
```

`--packages` is not optional here. It is opt-in because it needs root, but mise
downloads and cargo builds link, so nothing after it succeeds without
`build-essential`, `curl` and `unzip`.

Expect this to take a while on a fresh box: it installs Rust and Go toolchains
and builds `gh-dash` and `gh-review` from pinned upstreams plus local patches.

## 5. Make zsh the login shell

**Do this in the same sitting as step 4, not later.** Bash is not configured by
this repo — there is no `~/.bashrc` — so between installing and switching, a
login shell gets only what `~/.profile` sets. That is enough to keep `PATH`
working and nothing else.

```sh
chsh -s "$(command -v zsh)"
```

Still manual, and still deliberately so: it needs a password, and switching to a
shell that will not start costs a trip to a TTY. Before running it, confirm all
three of the things that make it safe — that zsh runs, that it is a legal login
shell, and that you are not already on it:

```sh
zsh -c 'exit' && echo "zsh runs"
grep -qxF "$(command -v zsh)" /etc/shells && echo "listed in /etc/shells"
getent passwd "$USER" | cut -d: -f7
```

Then close the terminal and reopen it.

## 6. Nix and Home Manager

Tier 0 of `packages/manifest.yaml` lives in
[WiseOS](https://github.com/tjwise99/WiseOS), not here. Until this step runs,
the tools it owns have config deployed on this box and no binary behind it —
`ranger` and `htop` are the visible ones, since `profiles/base.conf.yaml` links
their config directories regardless.

Written from the laptop against Debian's packaging, not a running Ubuntu box.
Step 2's pre-flight is what confirms these names.

`./install --packages` already installed `nix-bin` and `nix-setup-systemd`. Two
things the package does not do on its own:

```sh
sudo nix-store --init
printf 'experimental-features = nix-command flakes\n' | sudo tee -a /etc/nix/nix.conf
sudo systemctl enable --now nix-daemon.socket
```

Then the group gating the daemon socket:

```sh
getent group nix-users && sudo usermod -aG nix-users "$USER"
```

That takes effect on next login. Then:

```sh
git clone https://github.com/tjwise99/WiseOS.git ~/code/WiseOS
nix run home-manager/release-26.05 -- switch --flake ~/code/WiseOS#wsl
```

`#wsl` rather than `#wise`: both outputs come from one function taking the
username as its only argument, so an account that is not `wise` is a one-line
change in `WiseOS/flake.nix`.

Then re-run the installer. Step 4 ran before any of tier 0 existed, so anything
needing it reported a skip — `gh-dash` is the one that does:

```sh
./install
```

## 7. Verify

```sh
python3 tools/check-manifest.py --deployed
./asdf/verify-tools.sh
python3 packages/resolve.py --verify
```

All three exit 0 on a correct machine. Then in a new terminal:

```sh
bindkey -lL main          # expect: bindkey -A viins main
echo $HISTFILE            # expect: ~/.zhistory
bindkey -M vicmd v        # expect: "v" edit-command-line
```

And the check that the login shell alone cannot make — that a *non-interactive*
zsh has the toolchain, which is what `~/.zshenv` exists for:

```sh
env -i HOME="$HOME" zsh -c 'command -v node'   # expect: a path under ~/.local/share/mise/installs/node
env -i HOME="$HOME" zsh -c 'command -v rg'     # expect: ~/.nix-profile/bin/rg
env -i HOME="$HOME" zsh -c 'printf DATA'       # expect: DATA, and nothing else
```

The first two are the tier boundary: mise keeps the runtimes and Nix owns the CLI
tools; the README's Toolchain section says which wins when both carry one.

The third matters as much as either. `ssh host <command>` runs a
non-interactive shell whose stdout *is* the command's output, so anything
printed from `~/.zshenv` ends up prepended to the caller's data.

Last, the pair — the same tool answering the same way whichever shell asks:

```sh
env -i HOME="$HOME" zsh -c   'command -v jq'
env -i HOME="$HOME" zsh -lic 'command -v jq'
```

Either answer alone looks correct; only the pair catches `/etc/profile`
prepending after `~/.zshenv` has set the order.

## 8. Expected to differ from the laptop, correctly

- No `~/.config/zsh/x.zsh`, so no `fixWindows` alias. That file is
  deployed by the desktop profile alone and `zsh/zshrc` tests for it.
- No theme, Sway or waybar links. Those are desktop-profile links,
  and this host has no desktop session of its own. `clip` is linked here too,
  and uses `clip.exe`.
- History starts empty. `~/.zhistory` is per-machine and never synced.
- `gh` is unauthenticated until `gh auth login` is run here; `shell/env.sh`
  lifts the token out of the keyring and skips the block silently when there is
  none.
- `zenity` is installed on both hosts and backs `SUDO_ASKPASS`, but it only
  engages where a display exists. Under WSL that is WSLg, so it works; over ssh
  without forwarding it correctly does nothing.

## 9. The always-on lead session

A Claude Code session that exists whenever the distro is up, from which other
sessions are spawned. Four pieces:

| Piece | What it is |
| --- | --- |
| `bin/claude-spawn` | Linked to `~/.local/bin/claude-spawn` by the base profile. `claude-spawn <dir> [name]` starts a detached tmux session `name` (default: the basename of `dir`) with `dir` as its working directory, running Claude Code under `name` as both its display name and its Remote Control name, so each session is listed by that name in the Claude app, and prints its `tmux attach -t <name>` command. An existing session of that name is left alone and said so. A `dir` that does not exist is refused. |
| `systemd/claude-lead.service` | A user unit, linked by `profiles/wsl.conf.yaml` and enabled by `systemd/enable-lead.sh`. Runs `claude-spawn ~/claude-lead wsl-lead-dispatcher` at boot, creating `~/claude-lead` if it is missing. The lead has a folder of its own because Claude Code never saves workspace trust for the home directory: a lead started in `~` stops at the trust prompt on every boot. `KillMode=process` leaves the tmux server running after the start; `systemctl --user stop claude-lead` kills only the `wsl-lead-dispatcher` session. |
| User linger | `systemd/enable-lead.sh` runs `loginctl enable-linger "$USER"`, which lets the user manager, and so the unit, start at boot with no login. It warns if linger cannot be enabled. |
| `claude/settings.json` | An allow rule for `Bash(claude-spawn:*)`, so the lead spawns sessions without a permission prompt. |

`./install` does the Linux side, except one prompt: the first start of the lead in a new `~/claude-lead` asks whether to trust that folder. Answer it once (`tmux attach -t wsl-lead-dispatcher`, choose *Yes, I trust this folder*, detach with Ctrl-b d); Claude Code saves it, and later boots start straight at the prompt. The one Windows-side step is that WSL only boots
when something calls it, so nothing starts the unit after a Windows restart until
a Task Scheduler task at logon does. Find the distro name with `wsl -l -q`, then
paste once into PowerShell on Windows:

```powershell
$a = New-ScheduledTaskAction -Execute 'wsl.exe' -Argument '-d <distro> --exec sleep infinity'
$t = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
$s = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero)
Register-ScheduledTask -TaskName 'WSL boot' -Action $a -Trigger $t -Settings $s
```

`wsl.exe` starts the distro, and with it the user manager and the unit.
`sleep infinity` keeps a WSL client attached, because a distro with no client
shuts down after its idle timeout, tmux server or not. The task runs in the
background with no time limit and no window of its own to close.

**Unverified.** Windows interop is broken inside the session that wrote this, so
the keep-alive could not be measured. Until the owner runs the task, waits past
the idle timeout, and sees `wsl-lead-dispatcher` in `tmux ls` from a fresh terminal, treat it as
a design, not a fact.

Nothing restarts the session if Claude exits; the tmux session ends with it.
`systemctl --user restart claude-lead` brings it back.

Use it:

```sh
tmux attach -t wsl-lead-dispatcher   # the lead; detach with Ctrl-b d
tmux ls                      # every session
tmux attach -t <name>        # any other, by name
claude-spawn ~/some/repo     # what the lead runs to start one
```

**Why tmux and not Windows Terminal tabs.** Opening a tab from inside the distro
means calling `wt.exe` or `wsl.exe` through WSL's Windows interop, and that can
break with `UtilAcceptVsock ... accept4 failed 110` until the VM restarts. A
tmux-hosted session needs no interop: it is a process in the distro, and the
terminal that attaches to it is whichever one the owner opens.

Prove it after `./install`: `systemctl --user status claude-lead` is active,
`tmux ls` lists `wsl-lead-dispatcher`, and `tmux capture-pane -p -t wsl-lead-dispatcher` shows Claude Code's prompt.
