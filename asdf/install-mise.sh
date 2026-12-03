#!/usr/bin/env bash
# Install the pinned mise binary into ~/.local/bin.
#
# Pinned and checksummed rather than "latest": this runs before any package
# manager is trusted to exist, so it needs only curl and sha256sum. linux-x64 is
# the one architecture every profile uses.
set -euo pipefail

VERSION="2026.12.0"
SHA256="b917962e5d89fb23b9b7ae313bcae836b8270f52a8627b2c62451bb36db0615c"
INSTALL_DIR="${HOME}/.local/bin"

if [ "$(uname -s)/$(uname -m)" != "Linux/x86_64" ]; then
    echo "no pinned mise binary for $(uname -s)/$(uname -m)" >&2
    exit 1
fi

if [ -x "${INSTALL_DIR}/mise" ] &&
    [ "$("${INSTALL_DIR}/mise" --version 2>/dev/null | cut -d' ' -f1)" = "${VERSION}" ]; then
    echo "mise ${VERSION} already installed"
    exit 0
fi

tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

curl -fsSL "https://github.com/jdx/mise/releases/download/v${VERSION}/mise-v${VERSION}-linux-x64" \
    -o "${tmp}/mise"

if [ "$(sha256sum "${tmp}/mise" | cut -d' ' -f1)" != "${SHA256}" ]; then
    echo "mise ${VERSION} checksum mismatch" >&2
    exit 1
fi

mkdir -p "${INSTALL_DIR}"
install -m 0755 "${tmp}/mise" "${INSTALL_DIR}/mise"
echo "mise ${VERSION} installed to ${INSTALL_DIR}/mise"
