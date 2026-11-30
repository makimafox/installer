#!/usr/bin/env bash
set -u
ROOT="$(cd "$(dirname "$0")" && pwd)"
source "$ROOT/lib/homebrew.sh"
source "$ROOT/lib/bootstrap.sh"
source "$ROOT/lib/catalog.sh"
source "$ROOT/lib/installer.sh"
source "$ROOT/lib/profiles.sh"
source "$ROOT/lib/tui.sh"
usage() { cat <<'HELP'
Usage: ./install.sh [command/options]
  --help                         Show help
  --list                         List catalog packages
  --list-installed               List installed Homebrew packages
  --install --cask PKG           Install a Cask
  --install --formula PKG        Install a Formula
  --profile NAME                 Install a profile
  --validate-catalog             Validate package catalogs
  --validate-profiles            Validate profiles
  --dry-run                      Preview without system changes
  --yes                          Authorize installation without a TTY
HELP
}
cmd=interactive type= pkg= profile= dry=0 yes=0 seen_type=0 seen_cmd=0
while (($#)); do case "$1" in
  --help|-h) usage; exit 0;;
  --list|--list-installed|--validate-catalog|--validate-profiles|--install|--profile)
    [[ $seen_cmd == 0 ]] || { echo 'Conflicting operations' >&2; exit 2; }; seen_cmd=1
    case "$1" in --list) cmd=list;; --list-installed) cmd=installed;; --validate-catalog) cmd=validate-catalog;; --validate-profiles) cmd=validate-profiles;; --install) cmd=install;; --profile) cmd=profile; [[ $# -ge 2 && -n $2 ]] || { echo '--profile requires a name' >&2; exit 2; }; profile=$2; shift;; esac;;
  --cask|--formula) [[ $seen_type == 0 ]] || { echo 'Conflicting package types' >&2; exit 2; }; type=${1#--}; seen_type=1;;
  --dry-run) dry=1;; --yes) yes=1;;
  --uninstall|--upgrade|--upgrade-all|--autoremove|--zap|--confirm-zap|--reinstall) echo "Removed unsupported operation: $1" >&2; exit 2;;
  --*) echo "Unknown argument: $1" >&2; exit 2;;
  *) [[ -z $pkg ]] || { echo 'Unexpected extra argument' >&2; exit 2; }; pkg=$1;;
esac; shift; done
case "$cmd" in
 install) [[ $seen_type == 1 && -n $pkg ]] || { echo '--install requires --cask/--formula and package identifier' >&2; exit 2; };;
 profile) [[ -z $pkg && $seen_type == 0 ]] || { echo 'Unexpected package argument for profile' >&2; exit 2; };;
 *) [[ -z $pkg && $seen_type == 0 ]] || { echo 'Unexpected package arguments' >&2; exit 2; };;
esac
[[ $cmd != interactive || ( $dry == 0 && $yes == 0 ) ]] || { echo 'Install options require an operation' >&2; exit 2; }
case "$cmd" in list) catalog_list; exit $?;; validate-catalog) catalog_validate; exit $?;; validate-profiles) profile_validate; exit $?;; esac
if [[ $cmd == interactive ]]; then platform_check || exit 1; brew_init 0 0 1 || exit 1; main_menu; exit $?; fi
if [[ $cmd == installed ]]; then brew_init "$dry" "$yes" 0 || exit 1; brew_list_installed; exit $?; fi
brew_init "$dry" "$yes" 0 || exit 1
case "$cmd" in
 install) install_one "$type" "$pkg" "$dry" "$yes";;
 profile) profile_install "$profile" "$dry" "$yes";;
esac
