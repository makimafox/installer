#!/usr/bin/env bash
profile_validate() {
  catalog_validate || { echo 'Invalid package catalog' >&2; return 1; }
  local f t p found
  for f in "$ROOT"/profiles/*.txt; do
    [[ -s "$f" ]] || { echo "Empty profile: $f" >&2; return 1; }
    while IFS=$'\t' read -r t p; do
      [[ -z "$t" || "$t" == \#* ]] && continue
      [[ "$t" == cask || "$t" == formula ]] && valid_pkg "$p" || return 1
      found=$(awk -F '\t' -v p="$p" -v t="$t" '$2==p && $3==t {n++} END {print n+0}' "$ROOT"/packages/*.tsv)
      [[ "$found" == 1 ]] || { echo "Unknown profile package: $t $p" >&2; return 1; }
    done < "$f"
  done
}
profile_selection() { local file="$ROOT/profiles/$1.txt"; [[ -s "$file" ]] || { echo "Unknown or empty profile: $1" >&2; return 2; }; profile_validate || return 1; awk -F '\t' '{print $1 ":" $2}' "$file"; }
profile_install() { local name=$1 dry=$2 yes=$3 selection; selection=$(profile_selection "$name") || return $?; printf 'Profile preview (%s):\n%s\n' "$name" "$selection"; install_selection "$selection" "$dry" "$yes"; }
