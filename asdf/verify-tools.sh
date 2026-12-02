#!/usr/bin/env bash
# Assert every tool in the global mise config is actually installed.
#
# `mise install` exits 0 when it read no config at all, which yields a machine
# with no toolchain while reporting success. This turns that, and any declared
# tool left uninstalled, into a non-zero exit, which fails ./install.
set -uo pipefail

export PATH="${HOME}/.local/bin:${PATH}"

if ! command -v mise >/dev/null 2>&1; then
    echo "mise is not on PATH after install" >&2
    exit 1
fi

# An empty list is as wrong as a missing tool: the config was never read.
declared="$(mise ls --global)" || {
    echo "mise ls --global failed" >&2
    exit 1
}
if [ -z "${declared}" ]; then
    echo "mise lists no global tools — is ~/.config/mise/config.toml linked?" >&2
    exit 1
fi

missing="$(mise ls --global --missing)" || {
    echo "mise ls --global --missing failed" >&2
    exit 1
}
if [ -n "${missing}" ]; then
    echo "MISSING:" >&2
    echo "${missing}" >&2
    exit 1
fi

echo "${declared}"
