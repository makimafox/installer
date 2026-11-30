#!/usr/bin/env bash
main_menu() {
  command -v gum >/dev/null 2>&1 || { echo 'Interactive mode requires Gum.' >&2; return 1; }
  while :; do
    local choice
    choice=$(gum choose --header 'macOS Setup' 'Install Applications' 'Install CLI Tools' 'Install from Profile' 'Exit') || return 0
    case "$choice" in
      'Install Applications') tui_install_type cask;;
      'Install CLI Tools') tui_install_type formula;;
      'Install from Profile') tui_profile;;
      Exit) return 0;;
    esac
  done
}
tui_install_type() {
  local t=$1 category choices selected
  category=$(printf '%s\n' Search "$(awk -F '\t' -v t="$t" '$3==t {print $4}' "$(catalog_file "$t")" | LC_ALL=C sort -u)" | gum choose --header 'Choose a category') || return 0
  if [[ "$category" == Search ]]; then
    choices=$(awk -F '\t' -v t="$t" '$3==t {print $1 " [" $2 "] — " $5}' "$(catalog_file "$t")" | gum filter --placeholder 'Search packages') || return 0
  else
    choices=$(awk -F '\t' -v t="$t" -v c="$category" '$3==t && $4==c {print $1 " [" $2 "] — " $5}' "$(catalog_file "$t")")
  fi
  [[ -n "$choices" ]] || { gum style 'No packages found.'; return 0; }
  selected=$(printf '%s\n' "$choices" | gum choose --no-limit --header 'Select packages') || return 0
  tui_install_selection "$t" "$selected"
}
tui_install_selection() {
  local t=$1 selection=$2 line pkg failed=0
  local -a installed=() skipped=() failures=()
  [[ -n "$selection" ]] || { gum style 'No packages selected.'; return 0; }
  printf 'Installation preview\n'
  while IFS= read -r line; do
    pkg=$(printf '%s\n' "$line" | sed -n 's/.*\[\([^]]*\)\].*/\1/p'); [[ -n "$pkg" ]] || continue
    if brew list "--$t" "$pkg" >/dev/null 2>&1; then printf 'Skipped (installed): %s:%s\n' "$t" "$pkg"; skipped+=("$t:$pkg"); else printf 'Install: %s:%s\n' "$t" "$pkg"; fi
  done <<EOF_PREVIEW
$selection
EOF_PREVIEW
  gum confirm 'Install the selected packages?' || { gum style 'Installation cancelled.'; return 0; }
  while IFS= read -r line; do
    pkg=$(printf '%s\n' "$line" | sed -n 's/.*\[\([^]]*\)\].*/\1/p'); [[ -n "$pkg" ]] || continue
    if brew list "--$t" "$pkg" >/dev/null 2>&1; then continue; fi
    gum style "Installing $pkg"
    if install_one "$t" "$pkg" 0 1; then installed+=("$t:$pkg"); else failures+=("$t:$pkg"); failed=1; fi
  done <<EOF_INSTALL
$selection
EOF_INSTALL
  printf 'Summary\nInstalled:'; printf ' %s' "${installed[@]}"; printf '\nSkipped:'; printf ' %s' "${skipped[@]}"; printf '\nFailed:'; printf ' %s' "${failures[@]}"; printf '\n'
  return "$failed"
}
tui_profile() {
  local profile file selection t p
  profile=$(gum choose --header 'Choose a profile' minimal developer fullstack designer data-science devops) || return 0
  file="$ROOT/profiles/$profile.txt"
  profile_validate || return 1
  [[ -s "$file" ]] || { gum style 'Profile is empty.'; return 0; }
  selection=$(awk -F '\t' '{print $1 ":" $2}' "$file" | gum choose --no-limit --header "Customize $profile profile") || return 0
  [[ -n "$selection" ]] || { gum style 'No packages selected.'; return 0; }
  printf 'Profile preview: %s\n' "$profile"
  while IFS=: read -r t p; do if brew list "--$t" "$p" >/dev/null 2>&1; then printf 'Skip (installed): %s:%s\n' "$t" "$p"; else printf 'Install: %s:%s\n' "$t" "$p"; fi; done <<EOF_PROFILE
$selection
EOF_PROFILE
  gum confirm "Install selected packages from $profile?" || { gum style 'Installation cancelled.'; return 0; }
  install_selection "$selection" 0 1
}
