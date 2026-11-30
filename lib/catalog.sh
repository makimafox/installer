#!/usr/bin/env bash
catalog_file() { [[ $1 == cask ]] && printf '%s' "$ROOT/packages/applications.tsv" || printf '%s' "$ROOT/packages/cli.tsv"; }
catalog_list() { for f in "$ROOT"/packages/*.tsv; do awk -F '\t' 'NF==5 {print}' "$f"; done; }
catalog_validate() {
  awk -F '\t' 'NF!=5 || ($3!="cask" && $3!="formula") || $2 !~ /^[a-zA-Z0-9@._+-]+$/ {exit 1} { key=$3 ":" $2; if (seen[key]++) exit 1 }' "$ROOT"/packages/*.tsv
}
