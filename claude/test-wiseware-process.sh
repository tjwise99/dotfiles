#!/usr/bin/env bash
# Tests wiseware-process.sh against real git repositories and a stubbed curl.
set -u
hook="$(dirname "$(readlink -f "$0")")/wiseware-process.sh"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin"
cat > "$tmp/bin/curl" <<'STUB'
#!/usr/bin/env bash
[ -n "${CURL_FAIL:-}" ] && exit 22
printf '# WisewareOrg process\n'
STUB
chmod +x "$tmp/bin/curl"
fails=0
repo() { mkdir -p "$tmp/$1" && git -C "$tmp/$1" init -q && { [ -z "$2" ] || git -C "$tmp/$1" remote add origin "$2"; }; }
check() {
    local name="$1" dir="$2" want="$3" out
    out="$(CLAUDE_PROJECT_DIR="$tmp/$dir" PATH="$tmp/bin:$PATH" "$hook")"
    if [ "$want" = "" ]; then [ -z "$out" ] && return; else [ "$(printf '%s' "$out" | grep -c -- "$want")" -gt 0 ] && return; fi
    printf 'FAIL %s: got %q\n' "$name" "$out"; fails=$((fails + 1))
}
repo ssh git@github.com:WisewareOrg/wise-ci.git
repo https https://github.com/WisewareOrg/WiseKiosk
repo case git@github.com:wisewareorg/wise-ci.git
repo other git@github.com:tjwise99/dotfiles.git
repo lookalike git@github.com:WisewareOrgX/wise-ci.git
repo none ""
check "org over ssh" ssh "# WisewareOrg process"
check "org over https" https "# WisewareOrg process"
check "owner in another case" case "# WisewareOrg process"
check "another owner" other ""
check "an owner that only starts with the name" lookalike ""
check "no origin" none ""
check "not a repository" missing ""
CURL_FAIL=1 check "fetch failure" ssh "Could not fetch"
[ "$fails" -eq 0 ] && echo "wiseware-process: all cases pass"
exit "$fails"
