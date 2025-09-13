#!/usr/bin/env bash
set -euo pipefail

TAU_URL="${TAU_URL:-https://raw.githubusercontent.com/towre676-cloud/tau-install/main/tau}"
ELAN_SH="https://raw.githubusercontent.com/leanprover/elan/master/elan-init.sh"

kernel="$(uname -s 2>/dev/null || echo unknown)"
case "$kernel" in
  Darwin) OS=mac ;;
  Linux)  OS=linux ;;
  MINGW*|MSYS*|CYGWIN*) OS=windows ;;
  *) OS=linux ;;
esac

if [ "$OS" = "windows" ]; then BIN_DIR="${BIN_DIR:-/c/ProgramData/bin}"; else BIN_DIR="${BIN_DIR:-$HOME/.local/bin}"; fi
mkdir -p "$BIN_DIR"

fetch(){ if command -v curl >/dev/null 2>&1; then curl -fsSL "$1"; else wget -qO- "$1"; fi; }

tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
fetch "$TAU_URL" > "$tmp/tau"
chmod +x "$tmp/tau"
cp "$tmp/tau" "$BIN_DIR/tau"

case ":$PATH:" in *:"$BIN_DIR":*) ;; * )
  if [ "$OS" = "windows" ] && command -v cmd.exe >/dev/null 2>&1; then
    cmd.exe /c "setx PATH \"%PATH%;C:\\ProgramData\\bin\"" >/dev/null 2>&1 || true
  else
    shell_rc=""
    [ -f "$HOME/.bashrc" ] && shell_rc="$HOME/.bashrc"
    [ -z "$shell_rc" ] && [ -f "$HOME/.zshrc" ] && shell_rc="$HOME/.zshrc"
    [ -z "$shell_rc" ] && shell_rc="$HOME/.profile"
    printf '\nexport PATH="%s:$PATH"\n' "$BIN_DIR" >> "$shell_rc"
  fi
;; esac

if ! command -v lean >/dev/null 2>&1; then
  if [ "$OS" = "linux" ] || [ "$OS" = "mac" ]; then
    (curl -fsSL "$ELAN_SH" || wget -qO- "$ELAN_SH") | sh -s -- -y || true
  elif [ "$OS" = "windows" ] && command -v powershell.exe >/dev/null 2>&1; then
    powershell.exe -NoLogo -NoProfile -Command "try{ iwr https://raw.githubusercontent.com/leanprover/elan/master/elan-init.ps1 -UseBasicParsing | iex } catch { exit 0 }" || true
  fi
fi

echo 'tau installed. Run "tau verify receipt.json <head> <root>" to gate any build.'
