#!/bin/bash
# agent-sessions installer - installs like Mole: a main command plus a short alias.
#
#   curl -fsSL https://raw.githubusercontent.com/SeitoMoyi/agent-sessions/main/install.sh | bash
#   curl -fsSL .../install.sh | bash -s -- --user
#
#   ./install.sh                  install to /usr/local/bin (asks for sudo if needed), like mole/mo
#   ./install.sh --user           install to ~/.local/bin, no sudo
#   ./install.sh --prefix DIR     install to DIR/bin
#   ./install.sh --uninstall [--user | --prefix DIR]
#   --no-mole                     leave Mole's `mo sessions` alone
#
# Installs:  PREFIX/bin/agent-sessions, PREFIX/bin/ags -> agent-sessions,
#            PREFIX/share/zsh/site-functions/_agent-sessions (zsh completion)
# Mole:      if ~/.config/mole/bin/sessions.sh exists, the old built-in copy is backed up
#            and replaced with a forwarder, so `mo sessions` keeps working.
set -euo pipefail

REPO="${AGS_REPO:-SeitoMoyi/agent-sessions}"; REF="${AGS_REF:-main}"
RAW="https://raw.githubusercontent.com/$REPO/$REF"
SRC=""   # empty when piped from curl: files are downloaded below
[ -n "${BASH_SOURCE[0]:-}" ] && [ -f "${BASH_SOURCE[0]}" ] && SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PREFIX=/usr/local; UNINSTALL=0; MOLE=1
while [ $# -gt 0 ]; do case $1 in
  --user) PREFIX="$HOME/.local";; --prefix) PREFIX=${2:?--prefix needs a directory}; shift;;
  --uninstall) UNINSTALL=1;; --no-mole) MOLE=0;;
  -h|--help) echo "usage: install.sh [--user | --prefix DIR] [--uninstall] [--no-mole]"; exit 0;;
  *) echo "unknown option: $1" >&2; exit 1;; esac; shift; done
[ "$EUID" -eq 0 ] && { echo "Run install.sh as yourself; it calls sudo only where needed." >&2; exit 1; }

BIN="$PREFIX/bin"; ZFN="$PREFIX/share/zsh/site-functions"
MOLE_SESS="${MOLE_DIR:-$HOME/.config/mole}/bin/sessions.sh"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/agent-sessions"
MOLE_BACKUP="$STATE/mole-sessions.sh.orig"
SHIM_MARK="# agent-sessions forwarder"

SUDO=""
need_sudo() {  # dir → sets SUDO when dir (or its nearest existing parent) isn't writable
  local d=$1; while [ ! -d "$d" ]; do d=$(dirname "$d"); done
  if [ -w "$d" ]; then SUDO=""; else SUDO="sudo"; echo "Need administrator rights for $1"; fi
}
ok() { printf '\033[32m✓\033[0m %s\n' "$*"; }

if [ $UNINSTALL = 1 ]; then
  need_sudo "$BIN"
  $SUDO rm -f "$BIN/agent-sessions" "$BIN/ags" "$ZFN/_agent-sessions"
  ok "removed agent-sessions from $BIN"
  if [ $MOLE = 1 ] && [ -f "$MOLE_SESS" ] && grep -qF "$SHIM_MARK" "$MOLE_SESS"; then
    if [ -f "$MOLE_BACKUP" ]; then cp "$MOLE_BACKUP" "$MOLE_SESS"; ok "restored Mole's original sessions.sh"
    else rm -f "$MOLE_SESS"; ok "removed the mo sessions forwarder"; fi
  fi
  echo "Session trash (~/.agent-sessions-trash) and logs ($STATE) were kept."
  exit 0
fi

if [ -z "$SRC" ] || [ ! -f "$SRC/agent-sessions" ]; then   # run via curl | bash: fetch the files
  command -v curl >/dev/null || { echo "curl is required" >&2; exit 1; }
  SRC=$(mktemp -d); trap 'rm -rf "$SRC"' EXIT
  mkdir -p "$SRC/completions"
  echo "Downloading agent-sessions from github.com/$REPO ($REF)..."
  curl -fsSL "$RAW/agent-sessions" -o "$SRC/agent-sessions"
  curl -fsSL "$RAW/completions/_agent-sessions" -o "$SRC/completions/_agent-sessions" || true
fi
for t in sqlite3 perl; do command -v $t >/dev/null || { echo "$t is required" >&2; exit 1; }; done
/bin/bash -n "$SRC/agent-sessions"

need_sudo "$BIN"
$SUDO mkdir -p "$BIN" "$ZFN"
$SUDO install -m 755 "$SRC/agent-sessions" "$BIN/agent-sessions"
$SUDO ln -sf agent-sessions "$BIN/ags"
[ -f "$SRC/completions/_agent-sessions" ] && $SUDO install -m 644 "$SRC/completions/_agent-sessions" "$ZFN/_agent-sessions"
ok "installed $BIN/agent-sessions and alias $BIN/ags ($("$BIN/agent-sessions" version))"

if [ $MOLE = 1 ] && [ -f "$MOLE_SESS" ]; then
  mkdir -p "$STATE"
  if ! grep -qF "$SHIM_MARK" "$MOLE_SESS"; then cp "$MOLE_SESS" "$MOLE_BACKUP"; fi
  cat > "$MOLE_SESS" <<EOF
#!/bin/bash
$SHIM_MARK: \`mo sessions\` now runs the standalone tool.
# Original Mole copy backed up at $MOLE_BACKUP
for c in "$BIN/agent-sessions" "\$HOME/.local/bin/agent-sessions" /usr/local/bin/agent-sessions; do
  [ -x "\$c" ] && AGS_PROG="mo sessions" exec "\$c" "\$@"
done
echo "agent-sessions is not installed: https://github.com/$REPO" >&2; exit 1
EOF
  chmod 755 "$MOLE_SESS"
  ok "mo sessions now forwards to agent-sessions"
fi

case ":$PATH:" in *":$BIN:"*) ;; *) echo "Note: add $BIN to PATH";; esac
if command -v zsh >/dev/null && ! zsh -c 'print -l $fpath' 2>/dev/null | grep -qx "$ZFN"; then
  echo "Note: for zsh completion add to ~/.zshrc (before compinit):  fpath=($ZFN \$fpath)"
fi
echo "Run 'ags' to pick sessions to remove, 'ags --help' for all commands."
