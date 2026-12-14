# Migrating from `homeshick` to Nix Home Manager

Runbook for converting an existing machine (single-user or multi-user macOS workstation) from `homeshick` to 100% Nix Home Manager backed by a shared checkout at `/Users/Shared/dotfiles`.

---

## 1. One-Time Machine Setup (Primary Admin Account)

1. **Install multi-user Nix** (e.g., Determinate Nix Installer). The `/nix/store` and binary cache are automatically shared across all local user accounts.
2. **Clone the unified repo** to `/Users/Shared/dotfiles` and set group permissions for `staff` (`750` for read-only alt accounts; change `g-w` to `g+w` for `770` if alt accounts should edit):
   ```bash
   git clone https://github.com/aarcro/dotfiles.git /Users/Shared/dotfiles
   chgrp -R staff /Users/Shared/dotfiles
   chmod -R u+rwX,g+rX,g-w,o-rwx /Users/Shared/dotfiles
   ```
3. **Export any macOS app configs** no longer managed as raw plists (e.g., BetterTouchTool via its built-in export/import).

---

## 2. Per-User Migration (Repeat for Each Account)

For alt accounts without a GUI login session, always enter with a full login shell so Nix `PATH`, `USER`, and `HOME` are set correctly:
```bash
sudo su - <username>
```

### A. Pre-Flight Safety Checks
1. **Check for uncommitted local edits** in the old castle before deleting it:
   ```bash
   git -C "$HOME/.homesick/repos/dotfiles" status -sb
   git -C "$HOME/.homesick/repos/dotfiles" diff
   ```
2. **Audit existing `.homesick` symlinks** so nothing unexpected is lost:
   ```bash
   find "$HOME" -maxdepth 3 -type l -ls 2>/dev/null | grep homesick
   ```
3. **Fix `~/.ssh` permissions** (OpenSSH `StrictModes` requires `0700` on `~/.ssh` when `authorized_keys` is symlinked into `/nix/store`):
   ```bash
   chmod 700 "$HOME/.ssh"
   ```

### B. Remove `homeshick` Symlinks & Retired Directories
Home Manager's `just switch` automatically unlinks foreign symlinks for files *it manages*, but retired castle items (`.vimrc`, `.vim/`, `.LaunchAgents/`, `.vagrant.d/`, `Terminal.plist`) should be removed explicitly:

```bash
rm -f "$HOME/.bashrc" \
      "$HOME/.dir_colors" \
      "$HOME/.vimrc" \
      "$HOME/.ssh/authorized_keys" \
      "$HOME/Library/Preferences/com.apple.Terminal.plist"

# Remove homeshick-managed symlinks in ~/bin (keeps any real local scripts)
find "$HOME/bin" -maxdepth 1 -type l -delete 2>/dev/null || true

# Remove retired directories and homeshick itself
rm -rf "$HOME/.LaunchAgents" \
       "$HOME/.vagrant.d" \
       "$HOME/.vim" \
       "$HOME/.homesick"

# Ensure ~/.config/home-manager exists for optional per-user local.nix
mkdir -p "$HOME/.config/home-manager"
```

### C. Bootstrap & Activate Home Manager
On alt accounts, whitelist `/Users/Shared/dotfiles` once before the first bootstrap (`home.nix` sets `safe.directory = "/Users/Shared/dotfiles"` permanently after switch):
```bash
git config --global --add safe.directory /Users/Shared/dotfiles
```

Then run the bootstrap from `/Users/Shared/dotfiles`:
```bash
cd /Users/Shared/dotfiles
./do_setup
```
*(Or, if `just` is already on `PATH`: `just dry-run && just switch`. Note: build output writes to `~/.cache/home-manager/result` so multiple users never collide inside `/Users/Shared/dotfiles`.)*

If this user needs small overrides (different git email, extra packages, etc.), create `~/.config/home-manager/local.nix` and re-run `just switch`.

If the account's login shell is still `bash` (Home Manager does not modify macOS Directory Services), switch it to `zsh`:
```bash
chsh -s /bin/zsh
```
*(Or from an admin account: `sudo chsh -s /bin/zsh <username>`.)*

---

## 3. Per-User Verification Checklist

Run these checks for each migrated user:
```bash
# 1. Zero remaining homeshick symlinks
find "$HOME" -maxdepth 2 -type l -ls 2>/dev/null | grep homesick || echo "OK: no homesick symlinks"

# 2. Fresh zsh shell loads cleanly with cyan directories (di=00;36) and expected tools
TERM=xterm-256color zsh -ic '
  printf "%s\n" "$LS_COLORS" | tr ":" "\n" | grep "^di="
  alias ls gs vissh
  which nvim _fzf_lcp.sh
'

# 3. Fresh bash shell also gets shared aliases & colors
TERM=xterm-256color bash -ic 'printf "%s\n" "$LS_COLORS" | tr ":" "\n" | grep "^di="'

# 4. FiraCode Nerd Font installed (macOS)
ls "$HOME/Library/Fonts/HomeManager/truetype/NerdFonts/FiraCode" | head -n 5
```
