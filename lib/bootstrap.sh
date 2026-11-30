#!/usr/bin/env bash
platform_check() { [[ "$(uname -s)" == Darwin ]] || { echo 'This installer supports macOS only.' >&2; return 1; }; case "$(uname -m)" in arm64|x86_64) return 0;; *) echo 'Unsupported CPU architecture.' >&2; return 1;; esac; }
confirm_bootstrap() {
  [[ "$1" == 1 ]] && return 0
  if command -v gum >/dev/null 2>&1; then gum confirm "$2"; return $?; fi
  [[ -t 0 ]] || { echo 'Bootstrap confirmation requires a TTY or --yes.' >&2; return 1; }
  local answer
  printf '%s [y/N] ' "$2" >/dev/tty
  IFS= read -r answer </dev/tty || return 1
  [[ "$answer" == y || "$answer" == Y || "$answer" == yes || "$answer" == YES ]]
}
discover_brew_path() {
  command -v brew >/dev/null 2>&1 && return 0
  local candidate
  for candidate in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [[ -x "$candidate" ]]; then PATH="${candidate%/brew}:$PATH"; export PATH; return 0; fi
  done
  return 1
}
ensure_homebrew() {
  discover_brew_path && return 0
  [[ "$1" == 1 ]] && { echo 'DRY RUN: Homebrew is missing; no bootstrap performed.'; return 1; }
  confirm_bootstrap "$2" 'Homebrew is missing. Install it using the official Homebrew installer?' || return 1
  /bin/bash -c "$(/usr/bin/curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)" || return 1
  discover_brew_path
}
ensure_gum() {
  command -v gum >/dev/null 2>&1 && return 0
  [[ "$1" == 1 ]] && { echo 'DRY RUN: Gum is missing; no bootstrap performed.'; return 1; }
  confirm_bootstrap "$2" 'Gum is missing. Install it with Homebrew?' || return 1
  brew install gum
}
