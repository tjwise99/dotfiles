#!/usr/bin/env bash
# Remove what asdf and uv-managed Python left behind, once mise has replaced it.
#
# Deletes only after verify-tools.sh passes and the tools built against asdf's
# runtimes have been rebuilt against mise's; otherwise it changes nothing.
# Delete it, and its step in profiles/base.conf.yaml, once every host has run it.
set -uo pipefail

export PATH="${HOME}/.local/bin:${PATH}"
command -v mise >/dev/null 2>&1 && eval "$(mise env -C "${HOME}" -s bash)"

"$(dirname "${BASH_SOURCE[0]}")/verify-tools.sh" >/dev/null || {
    echo "skipped: asdf cleanup — the mise toolchain did not verify" >&2
    exit 1
}

# What was installed against asdf's runtimes must have been rebuilt against
# mise's before the old copies go; a failed rebuild leaves everything in place.
for tool in ccstatusline gh-review; do
    path="$(command -v "${tool}" 2>/dev/null)"
    case "${path}" in
        "" | "${HOME}/.asdf/"*)
            echo "skipped: asdf cleanup — ${tool} is ${path:-absent}, not a copy built against mise" >&2
            exit 1
            ;;
    esac
done

rm -rf "${HOME}/.asdf"
rm -f "${HOME}/.local/bin/asdf"

# uv's interpreters, and the python shims it links into ~/.local/bin. Only
# symlinks that resolve into uv's python directory go, so a python3 from
# anywhere else in ~/.local/bin stays.
uv_python="${HOME}/.local/share/uv/python"
for link in "${HOME}"/.local/bin/python*; do
    [ -L "${link}" ] || continue
    case "$(readlink -f "${link}")" in
        "${uv_python}"/*) rm -f "${link}" ;;
    esac
done
rm -rf "${uv_python}"

echo "ok: asdf and uv-managed Python removed"
