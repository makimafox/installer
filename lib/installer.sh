#!/usr/bin/env bash
install_one() {
  local t=$1 p=$2 dry=$3 yes=$4
  valid_pkg "$p" || { echo 'Invalid package identifier' >&2; return 2; }
  [[ "$t" == cask || "$t" == formula ]] || return 2
  if brew list "--$t" "$p" >/dev/null 2>&1; then echo "Skipped (installed): $t:$p"; return 0; fi
  [[ "$dry" == 1 ]] && { echo "DRY RUN: brew install --$t $p"; return 0; }
  confirm_action "$yes" "Install $t:$p?" || return 1
  brew install "--$t" "$p"
}
install_selection() {
  local selection=$1 dry=$2 yes=$3 failed=0 t p
  [[ -n "$selection" ]] || { echo 'No packages selected.'; return 0; }
  if [[ "$dry" != 1 ]]; then confirm_action "$yes" 'Install the selected packages?' || return 1; fi
  while IFS=: read -r t p; do
    [[ -n "$t" && -n "$p" ]] || continue
    install_one "$t" "$p" "$dry" 1 || failed=1
  done <<EOF_PACKAGES
$selection
EOF_PACKAGES
  return "$failed"
}
