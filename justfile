# Home Manager control panel (/Users/Shared/dotfiles/justfile)
# Bootstrap before `just` is installed: nix run nixpkgs#just -- switch

repo_dir := justfile_directory()
os := if os() == "macos" { "darwin" } else { os() }
arch := if arch() == "aarch64" { "arm64" } else { arch() }
default_target := repo_dir + "#" + os + "-" + arch
build_dir := env_var("HOME") + "/.cache/home-manager"
out_link := build_dir + "/result"

# Show available commands
default:
    @just --list

# Build the Home Manager generation without applying it
build target=default_target:
    mkdir -p "{{build_dir}}"
    cd "{{build_dir}}" && nix run home-manager -- build --impure --flake "{{target}}"

# Build and show what packages/versions changed compared to the active generation
diff target=default_target: (build target)
    #!/usr/bin/env bash
    set -euo pipefail
    current="$HOME/.local/state/nix/profiles/home-manager"
    if [[ -e "$current" ]]; then
        nix run nixpkgs#nvd -- diff "$current" "{{out_link}}"
    else
        echo "No active Home Manager profile yet; showing closure summary:"
        nix path-info -Sh "{{out_link}}"
    fi

# Dry-run activation (checks for file collisions in ~ without writing)
dry-run target=default_target:
    nix run home-manager -- switch -n --impure --flake "{{target}}"

# Apply configuration (unlinks foreign symlinks in ~, backs up real files to *.pre-nix-home-backup)
switch target=default_target: (build target)
    #!/usr/bin/env bash
    set -euo pipefail
    while IFS= read -r -d '' src; do
        rel="${src#{{out_link}}/home-files/}"
        dst="$HOME/$rel"
        if [[ -L "$dst" && "$(readlink "$dst")" != /nix/store/*-home-manager-files/* ]]; then
            echo "Unlinking foreign symlink: $dst"
            rm -f "$dst"
        fi
    done < <(find "{{out_link}}/home-files/" \( -type f -o -type l \) -print0)
    nix run home-manager -- switch -b pre-nix-home-backup --impure --flake "{{target}}"

# Update flake.lock inputs (run `just diff` afterward to inspect changes before switching)
update:
    cd "{{repo_dir}}" && nix flake update

# Launch the freshly built Neovim before applying globally
nvim-test target=default_target: (build target)
    "{{out_link}}/home-path/bin/nvim"

# List past Home Manager generations (for rollback reference)
generations:
    nix run home-manager -- generations

# Read Home Manager news for this configuration
news target=default_target:
    nix run home-manager -- news --impure --flake "{{target}}"

# Remove build symlink and collect unreferenced Nix store paths
clean:
    rm -f "{{out_link}}"
    nix store gc

# Remove Home Manager generations older than 30 days and garbage-collect
clean-old:
    nix run home-manager -- expire-generations "-30 days"
    rm -f "{{out_link}}"
    nix store gc
