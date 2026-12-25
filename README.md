# dotfiles

Single repository for both:
- **Full Nix Home Manager environments** (macOS & Linux workstations, shared across multiple local user accounts)
- **Lightweight portable dotfiles** (`home/` homeshick castle for ephemeral Linux/EC2 boxes without Nix)

## Nix Home Manager Setup (Shared Multi-User Checkout)

1. Install multi-user Nix (e.g., via Determinate Nix Installer). The `/nix/store` and binary cache are automatically shared across all local users.
2. Clone this repo once to a shared location (recommended on macOS: `/Users/Shared/dotfiles`, owned by `staff` with `750` so alt accounts can read without world access, or `770` if they should also edit):
   ```bash
   git clone https://github.com/aarcro/dotfiles.git /Users/Shared/dotfiles
   chgrp -R staff /Users/Shared/dotfiles
   chmod -R u+rwX,g+rX,g-w,o-rwx /Users/Shared/dotfiles
   ```
   *(Migrating an existing `homeshick` machine? See [MIGRATION.md](./MIGRATION.md).)*
3. For each user account, run the bootstrap script (or `just switch` once `just` is installed):
   ```bash
   cd /Users/Shared/dotfiles
   ./do_setup
   ```
   `flake.nix` reads `$USER` and `$HOME` from the environment (`--impure`, handled automatically by `justfile`), so no usernames are stored in git.

### Per-User Overrides
- **Nix-level overrides:** Create `~/.config/home-manager/local.nix` (untracked). If present, `flake.nix` imports it automatically for that user (e.g., different git email, extra packages, host-specific tweaks):
  ```nix
  { pkgs, ... }: {
    programs.git.settings.user.email = "work@example.com";
  }
  ```
- **Shell-level overrides:** Create `~/.zshrc.local` or `~/.bashrc.local` (untracked).

### macOS App Settings (`macos/`)
These GUI apps aren't configured via raw plists; import them manually on a new machine:
- **Terminal.app:** Import `macos/Homebrew big.terminal` (double-click it, or Terminal → Settings → Profiles → Import) and set it as Default.
- **BetterTouchTool:** Import `macos/Aaron Standard.bttpreset` and `macos/BTT Clipboard Manager.bttpreset` (BetterTouchTool → Presets → Import Preset).
- **Ghostty:** Install `Ghostty.app` normally (`brew install --cask ghostty` or ghostty.org); Home Manager manages `~/.config/ghostty/config` automatically.

### Common `just` Commands (from `/Users/Shared/dotfiles`)
- `just diff` — build and diff packages against the active generation
- `just dry-run` — check for file collisions without applying
- `just switch` — build and activate the configuration
- `just update` — update `flake.lock` inputs
- `just generations` — list previous generations for rollback

## Ephemeral / Non-Nix Setup (homeshick)

On EC2 or other Linux boxes where you only want portable rc files (`home/`), `homeshick` works in both Bash and Zsh and ignores all Nix files outside `home/`:

```bash
git clone https://github.com/andsens/homeshick.git "$HOME/.homesick/repos/homeshick"
"$HOME/.homesick/repos/homeshick/bin/homeshick" clone aarcro/dotfiles
```
