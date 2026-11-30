#!/usr/bin/env bash
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP_TEST="$(mktemp -d "${TMPDIR:-/tmp}/installer-tests.XXXXXX")"
LOG="$TMP_TEST/invocations.log"
export MOCK_LOG="$LOG" MOCK_PREFIX="$TMP_TEST/prefix"
mkdir -p "$TMP_TEST/bin" "$TMP_TEST/empty" "$MOCK_PREFIX/bin" "$MOCK_PREFIX/sbin"
cleanup() { rm -rf "$TMP_TEST"; }
trap cleanup EXIT HUP INT TERM
cat > "$TMP_TEST/bin/uname" <<'MOCK'
#!/usr/bin/env bash
case "${1-}" in -s) printf '%s\n' "${MOCK_UNAME_S:-Darwin}";; -m) printf '%s\n' "${MOCK_UNAME_M:-arm64}";; *) exit 2;; esac
MOCK
cat > "$TMP_TEST/bin/brew" <<'MOCK'
#!/usr/bin/env bash
printf 'brew' >> "$MOCK_LOG"; printf ' <%s>' "$@" >> "$MOCK_LOG"; printf '\n' >> "$MOCK_LOG"
case "${1-}" in --prefix) printf '%s\n' "$MOCK_PREFIX";; list) exit 1;; shellenv) exit 99;; install) [[ "${MOCK_FAIL_PKG:-}" == "${3-}" ]] && exit 1; exit 0;; uninstall|upgrade|autoremove) exit 0;; *) exit 0;; esac
MOCK
cat > "$TMP_TEST/bin/gum" <<'MOCK'
#!/usr/bin/env bash
printf 'gum' >> "$MOCK_LOG"; printf ' <%s>' "$@" >> "$MOCK_LOG"; printf '\n' >> "$MOCK_LOG"
exit 1
MOCK
cp "$TMP_TEST/bin/brew" "$MOCK_PREFIX/bin/brew"
chmod +x "$TMP_TEST/bin/"* "$MOCK_PREFIX/bin/brew"
PATH="$TMP_TEST/bin:/usr/bin:/bin"; export PATH
source "$ROOT/lib/bootstrap.sh"; source "$ROOT/lib/homebrew.sh"; source "$ROOT/lib/catalog.sh"; source "$ROOT/lib/installer.sh"; source "$ROOT/lib/profiles.sh"
failures=0; passes=0
invalid_identifier() { if install_one formula 'x;touch' 1 1 2>/dev/null; then return 1; fi; }
platform_intel() { MOCK_UNAME_M=x86_64 platform_check; }
platform_silicon() { MOCK_UNAME_M=arm64 platform_check; }
dry_bootstrap_noop() { : > "$LOG"; local old_path=$PATH; PATH="$TMP_TEST/empty"; ensure_gum 1 0 >/dev/null 2>&1 && { PATH=$old_path; return 1; }; PATH=$old_path; ! grep -E 'brew <install>' "$LOG"; }
cli_type_commands() { : > "$LOG"; "$ROOT/install.sh" --install --cask bruno --yes >/dev/null && "$ROOT/install.sh" --install --formula httpie --yes >/dev/null; grep -q 'brew <install> <--cask> <bruno>' "$LOG" && grep -q 'brew <install> <--formula> <httpie>' "$LOG"; }
cli_no_mutations() { ! grep -E 'brew <(install|uninstall|upgrade|autoremove)>' "$LOG"; }
profiles_nonempty() { local p; for p in minimal developer fullstack designer data-science devops; do [[ -s "$ROOT/profiles/$p.txt" ]] || return 1; done; }
cli_help_no_dependencies() { env PATH="$TMP_TEST/bin:/usr/bin:/bin" "$ROOT/install.sh" --help >/dev/null; }
cli_catalog_linux() { env MOCK_UNAME_S=Linux PATH="$TMP_TEST/bin:/usr/bin:/bin" "$ROOT/install.sh" --validate-catalog; }
cli_profiles_linux() { env MOCK_UNAME_S=Linux PATH="$TMP_TEST/bin:/usr/bin:/bin" "$ROOT/install.sh" --validate-profiles; }
cli_linux_rejected() { local out; out=$(env MOCK_UNAME_S=Linux PATH="$TMP_TEST/bin:/usr/bin:/bin" "$ROOT/install.sh" --install --cask bruno --yes 2>&1) && return 1; [[ "$out" == *'supports macOS'* ]]; }
cli_install_dryrun() { env PATH="$TMP_TEST/bin:/usr/bin:/bin" "$ROOT/install.sh" --install --cask bruno --dry-run >/dev/null; }
cli_removed_rejected() { local out; out=$("$ROOT/install.sh" --uninstall 2>&1) && return 1; [[ "$out" == *'Removed unsupported operation'* ]]; }
install_failure_continues() { local out; MOCK_FAIL_PKG=bad; export MOCK_FAIL_PKG; if out=$(install_selection $'formula:bad\nformula:good' 0 1); then rc=0; else rc=$?; fi; unset MOCK_FAIL_PKG; [[ $rc == 1 ]] && grep -q '<good>' "$LOG"; }
check() { local label=$1; shift; if "$@"; then passes=$((passes + 1)); else echo "FAIL: $label" >&2; failures=$((failures + 1)); fi; }
 : > "$LOG"
check 'Claude Code catalog entry' grep -q $'Claude Code\tclaude-code\tcask' "$ROOT/packages/applications.tsv"
check 'Codex catalog entry' grep -q $'OpenAI Codex\tcodex\tcask' "$ROOT/packages/applications.tsv"
check 'catalog validation' catalog_validate
check 'Apple Silicon detection' platform_silicon
check 'Intel detection' platform_intel
check 'profile validation' profile_validate
check 'profiles populated' profiles_nonempty
check 'help no dependencies' cli_help_no_dependencies
check 'Linux catalog validation' cli_catalog_linux
check 'Linux profile validation' cli_profiles_linux
check 'Linux real operation rejected' cli_linux_rejected
check 'dry-run CLI install' cli_install_dryrun
check 'dry-run bootstrap is inert' dry_bootstrap_noop
check 'formula and cask command selection' cli_type_commands
check 'removed uninstall rejected' cli_removed_rejected
check 'formula dry-run no mutation' test "$(install_one formula jq 1 1)" = 'DRY RUN: brew install --formula jq'
check 'cask dry-run no mutation' test "$(install_one cask bruno 1 1)" = 'DRY RUN: brew install --cask bruno'
check 'composite identity accepted' catalog_validate
check 'invalid identifier rejected' invalid_identifier
check 'multiple install partial failure' install_failure_continues
: > "$LOG"
check 'dry-run no mutation' cli_no_mutations
if ((failures)); then echo "FAIL: $failures; PASS: $passes" >&2; exit 1; fi
echo "PASS: $passes assertions; FAIL: 0"
