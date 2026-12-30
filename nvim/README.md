# nvim

Vendored from <https://github.com/jsmith212/dotfiles>, `nvim/` at commit `fe34989`. An
[NvChad](https://nvchad.com) v2.5 config; upstream carries no licence file, so this copy is here by
the author's say-so rather than by a grant.

Not a submodule, because the upstream directory is not its own repository — pulling a change means
diffing that path and applying it by hand.

## Changed from upstream

The AI stack is removed: `zbirenbaum/copilot.lua` and `olimorris/codecompanion.nvim`, their
`configs/` files, `configs/fidget-spinner.lua` (used only by CodeCompanion's `init`) and
`configs/vectorcode.lua`, plus the `codecompanion` source and provider in `configs/blink.lua`. All
of it authenticates against a GitHub Copilot subscription this account does not have. Their three
entries are dropped from `lazy-lock.json` as well.

`lua/configs/.gitignore` is deleted. It listed `local_lspconfig.lua`, which upstream tracks anyway —
but `tools/sync.sh` commits with `git add -A`, so keeping the ignore here would mean the file exists
on this machine and on no other, while `lspconfig.lua` requires it unconditionally.

`lua/autocmds.lua` is added, and required from `init.lua`: it opens the file tree on launch, and closes
it with the last file so one `:q` still exits.

`colorful-winsep.nvim` is added: it outlines the current panel in the colour of Sway's focused border, which
`lua/plugins/init.lua` copies from `fg` in `theme/palette.toml`.

Removed because no project here uses them, or because they did nothing as configured: the Rust,
database (dadbod), emoji and dictionary completion, tmux-navigator, prettier.nvim, inline-fold and
nvim-coverage plugins, the personal snippets, and every Mason tool nothing in the config starts.

Saving formats a file only in a repository [wise-ci](https://github.com/WisewareOrg/wise-ci) checks,
with the settings of the wise-ci version in that repository's `.venv` (`lua/wise_ci.lua`,
`lua/configs/conform.lua`). Where none is installed the file is left as typed; `uv sync` installs it.
Svelte files need the Prettier plugin wise-ci caches when its TypeScript check runs. YAML, Markdown,
JSON, CSS and HTML are never formatted. shfmt's style is the one setting copied here, since wise-ci keeps it in
code.

clangd also attaches where a compile database `wise-ci.toml` names has been built.

## Depends on

Neovim 0.11+, and a `python3` that can build a venv before mason will install its Python tools. Both
come from Home Manager (WiseOS `home/wise.nix`); the repo README's Neovim section has the
version-pin reasoning and the two first-launch commands.

Nix code intelligence needs `nixd` on the PATH and is off without it.
