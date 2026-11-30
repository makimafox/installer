# macOS Setup

A lightweight install-only macOS setup tool using Bash 3.2, Homebrew, Gum, external TSV catalogs, and profile text files. Production package operations are restricted to macOS on Apple Silicon or Intel. No shell configuration is changed.

Run `./install.sh` for the interactive menu. Browse applications or CLI tools by category, search the catalog, select multiple packages, review installed status, and confirm before installation. Profiles can be previewed and customized before installing.

## Commands

- `./install.sh --help`
- `./install.sh --list`
- `./install.sh --list-installed`
- `./install.sh --install --cask bruno [--yes] [--dry-run]`
- `./install.sh --install --formula httpie [--yes] [--dry-run]`
- `./install.sh --profile developer [--yes] [--dry-run]`
- `./install.sh --validate-catalog`
- `./install.sh --validate-profiles`

`--yes` authorizes standard installs in noninteractive runs. Without it, a TTY confirmation is required. Dry-run performs no package install and does not bootstrap missing Homebrew or Gum. When dependencies are missing in normal use, the tool asks before installation. Homebrew bootstrap uses the official installation script after confirmation.

Catalog TSV fields: display name, identifier, type (`cask` or `formula`), category, description. Profiles list explicit typed references as `type<TAB>identifier`; package identity is the pair of type and identifier. Tests use temporary mocked `uname`, Homebrew, and Gum commands: `bash tests/test_installer.sh`.

## Manual macOS smoke test

On a disposable or newly provisioned Mac, run `./install.sh --help`, `./install.sh --validate-catalog`, and `./install.sh --validate-profiles`. Then run `./install.sh --install --cask bruno --dry-run` to confirm the preview. For the interactive path, launch `./install.sh`, cancel once with Escape, then select one known package and confirm only if you intend to install it. Bootstrap prompts for missing Homebrew or Gum require a separate real macOS check; the automated suite mocks those executables and never contacts the network.

Known limitation: Homebrew and Gum bootstrap behavior is validated through mocks only. The official Homebrew installer requires network access and may require administrator approval under Homebrew's own installer behavior.
