#!/usr/bin/env bash
brew_init() {
  platform_check || return 1
  ensure_homebrew "$1" "$2" || return 1
  local prefix
  prefix=$(brew --prefix) || { echo 'Unable to determine Homebrew prefix.' >&2; return 1; }
  PATH="$prefix/bin:$prefix/sbin:$PATH"; export PATH
  if [[ "${3:-0}" == 1 ]]; then ensure_gum "$1" "$2" || return 1; fi
}
valid_pkg() { [[ "$1" =~ ^[a-zA-Z0-9@._+-]+$ ]]; }
confirm_action() { [[ "$1" == 1 ]] && return 0; [[ -t 0 ]] && command -v gum >/dev/null 2>&1 || { echo 'Confirmation required; use --yes in non-interactive mode.' >&2; return 1; }; gum confirm "$2"; }
brew_list_installed() { brew list --formula --versions; brew list --cask --versions; }
