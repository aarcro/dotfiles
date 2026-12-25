{ config, pkgs, lib, username, homeDirectory, ... }:

let
  screenWcwidthLib = pkgs.stdenv.mkDerivation {
    pname = "screen-wcwidth";
    version = pkgs.utf8proc.version;
    dontUnpack = true;
    buildInputs = [ pkgs.utf8proc ];
    buildPhase = ''
      $CC -dynamiclib -O2 -Wall -Wextra \
        -lutf8proc \
        -install_name "$out/lib/libscreen-wcwidth.dylib" \
        -o libscreen-wcwidth.dylib \
        ${./nix/screen-wcwidth.c}
    '';
    installPhase = ''
      mkdir -p "$out/lib"
      cp libscreen-wcwidth.dylib "$out/lib/"
    '';
  };

  screenrcTruecolor = pkgs.writeText "screenrc-truecolor" ''
    unsetenv SCREENRC
    truecolor on
    source $HOME/.screenrc
  '';

  screenWrapper = pkgs.writeShellScript "screen-wrapper" ''
    set -euo pipefail

    real_screen="${pkgs.screen}/bin/screen-${pkgs.screen.version}"

    has_truecolor=0
    if [ "''${TERM_PROGRAM:-}" != "Apple_Terminal" ]; then
      case "''${COLORTERM:-}" in
        truecolor|24bit) has_truecolor=1 ;;
      esac
      case "''${TERM:-}" in
        xterm-ghostty|ghostty|xterm-kitty|alacritty|wezterm) has_truecolor=1 ;;
      esac
    fi

    if [ "$has_truecolor" = "1" ]; then
      tc_mode="on"
      if [ -z "''${COLORTERM:-}" ]; then
        export COLORTERM="truecolor"
      fi
      if [ -z "''${SCREENRC:-}" ]; then
        export SCREENRC="${screenrcTruecolor}"
      fi
    else
      tc_mode="off"
      unset COLORTERM
    fi

    # When attaching from outside an existing screen session, sync the target
    # session's truecolor flag to match the attaching terminal.
    if [ -z "''${STY:-}" ] && [ "$#" -gt 0 ]; then
      is_attach=0
      skip_next=0
      capture_session=0
      target=""
      for arg in "$@"; do
        if [ "$capture_session" = "1" ]; then
          target="$arg"
          capture_session=0
          continue
        fi
        if [ "$skip_next" = "1" ]; then
          skip_next=0
          continue
        fi
        case "$arg" in
          -X|-Q|-ls|-list|-wipe|-v|--version|-\?|--help)
            is_attach=0
            break
            ;;
          -S)
            capture_session=1
            ;;
          -c|-e|-h|-p|-s|-t|-T)
            skip_next=1
            ;;
          --)
            break
            ;;
          --*)
            ;;
          -*)
            case "$arg" in
              *[rRx]*) is_attach=1 ;;
            esac
            ;;
          *)
            if [ "$is_attach" = "1" ] && [ -z "$target" ]; then
              target="$arg"
            fi
            ;;
        esac
      done

      if [ "$is_attach" = "1" ]; then
        if [ -n "$target" ]; then
          "$real_screen" -S "$target" -X truecolor "$tc_mode" >/dev/null 2>&1 || true
        else
          "$real_screen" -X truecolor "$tc_mode" >/dev/null 2>&1 || true
        fi
      fi
    fi

    ${lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
      export DYLD_INSERT_LIBRARIES="${screenWcwidthLib}/lib/libscreen-wcwidth.dylib"
    ''}
    exec -a "$0" "$real_screen" "$@"
  '';

  screenPkg = pkgs.symlinkJoin {
    name = "screen-wrapped-${pkgs.screen.version}";
    paths = [ pkgs.screen ];
    postBuild = ''
      rm "$out/bin/screen" "$out/bin/screen-${pkgs.screen.version}"
      install -m 755 "${screenWrapper}" "$out/bin/screen"
      ln -s screen "$out/bin/screen-${pkgs.screen.version}"
    '';
  };

  ghosttyTerminfo =
    if pkgs.stdenv.hostPlatform.isDarwin then
      pkgs.ghostty-bin.terminfo
    else
      pkgs.ghostty.terminfo;
in
{
  home.username = username;
  home.homeDirectory = homeDirectory;
  home.stateVersion = "26.11";

  programs.home-manager.enable = true;

  assertions = [
    {
      assertion = !(lib.versionAtLeast pkgs.nodejs.version "26.0.0" && lib.versionOlder pkgs.nodejs.version "26.15.1");
      message = "Refusing to build with vulnerable Node.js ${pkgs.nodejs.version} (CVE-2026-143945); requires <26.0.0 or >=26.15.1.";
    }
  ];

  # Core CLI packages & fonts (git-lfs via programs.git)
  home.packages = with pkgs; [
    screenPkg
    ripgrep
    fd
    jq
    coreutils
    python3
    uv
    awscli2
    ruff
    just
    beads
    nodejs
    ngrok
    ghosttyTerminfo
    nerd-fonts.fira-code
  ];

  fonts.fontconfig.enable = true;

  home.sessionVariables = {
    LANG = "en_US.UTF-8";
    LC_CTYPE = "en_US.UTF-8";
    VISUAL = "nvim";
    CLICOLOR = "1";
    LSCOLORS = "gxFxCxDxBxegedabagacad";
  };

  home.sessionPath = [
    "$HOME/bin"
    "$HOME/.local/bin"
  ];

  # GNU Screen 5.0+ hangs on `source $HOME/.screenrc_local` if the file is missing.
  # Ensure an empty file exists without clobbering per-machine overrides.
  home.activation.ensureScreenrcLocal = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -e "$HOME/.screenrc_local" ]; then
      run touch "$HOME/.screenrc_local"
    fi
  '';

  # Portable baseline dotfiles from the homeshick castle (./home)
  home.file = {
    # Rewrite Screen 4.x caption color syntax in ./home/.screenrc to Screen 5.0 numeric syntax
    ".screenrc".text = builtins.replaceStrings
      [ ''caption always "%{= kw}%-w%{= BW}%n %t%{-}%+w %-= @%H - %Y-%d-%m"'' ]
      [ ''caption always "%{= 7;0}%-w%{+b 7;4}%n %t%{-}%+w %-= @%H - %Y-%d-%m"'' ]
      (builtins.readFile ./home/.screenrc);
    ".dir_colors".source = ./home/.dir_colors;
    ".shell_common".source = ./home/.shell_common;
    ".bashrc".source = ./home/.bashrc;
    ".config/git/ignore".source = ./home/.config/git/ignore;
    ".ssh/authorized_keys".source = ./home/.ssh/authorized_keys;
    "bin" = {
      source = ./home/bin;
      recursive = true;
    };
    # Expose Ghostty terminfo in ~/.terminfo so macOS /bin/zsh finds xterm-ghostty
    # even when sudo su - or SSH strips TERMINFO/TERMINFO_DIRS.
    ".terminfo" = {
      source = "${ghosttyTerminfo}/share/terminfo";
      recursive = true;
    };
  };

  programs.zsh = {
    enable = true;
    defaultKeymap = "emacs";
    enableCompletion = true;
    completionInit = ''
      autoload -Uz compinit
      zmodload zsh/datetime zsh/stat
      typeset -a _zcd_mtime
      if [[ -f "''${ZDOTDIR:-$HOME}/.zcompdump" ]] && zstat -A _zcd_mtime +mtime "''${ZDOTDIR:-$HOME}/.zcompdump" && (( EPOCHSECONDS - _zcd_mtime[1] < 86400 )); then
        compinit -C
      else
        compinit
      fi
      unset _zcd_mtime
    '';
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    history = {
      size = 10000;
      save = 10000;
      ignoreDups = true;
      ignoreSpace = true;
      share = true;
    };

    envExtra = ''
      # Auto-load direnv in non-interactive shells (e.g. agy) without wrapping commands
      if [[ ! -o interactive ]] && [[ -z "''${DIRENV_DIR:-}" ]] && command -v direnv >/dev/null 2>&1; then
        eval "$(direnv export zsh 2>/dev/null)"
      fi
    '';

    profileExtra = ''
      # macOS /etc/zprofile runs path_helper on login shells (including inside screen),
      # moving /usr/bin ahead of Nix profiles. Put Nix back at the front of PATH.
      typeset -U path
      path=(
        "$HOME/.nix-profile/bin"
        "/nix/var/nix/profiles/default/bin"
        $path
      )
    '';

    initContent = ''
      # Shared portable aliases, dircolors (cyan dirs), SSH agent helper, and functions
      if [[ -r "$HOME/.shell_common" ]]; then
        source "$HOME/.shell_common"
      fi

      # Optional machine-local overrides (not tracked by Home Manager)
      if [[ -r "$HOME/.zshrc.local" ]]; then
        source "$HOME/.zshrc.local"
      fi
    '';
  };

  programs.starship = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      add_newline = false;
      format = "$time$username$hostname$directory$git_branch$git_status$python$nix_shell$line_break$character";

      time = {
        disabled = false;
        format = "[$time]($style) ";
        time_format = "%H:%M:%S";
        style = "dimmed white";
      };

      username = {
        show_always = true;
        format = "[$user]($style)";
        style_user = "bold green";
        style_root = "bold red";
      };

      hostname = {
        ssh_only = false;
        format = "[@$hostname]($style) ";
        style = "bold green";
      };

      directory = {
        format = "[$path]($style) ";
        style = "bold cyan";
        truncation_length = 0;
        truncate_to_repo = false;
      };

      git_branch = {
        format = "[$symbol$branch]($style) ";
        style = "purple";
      };

      git_status = {
        format = "([\\[$all_status$ahead_behind\\]]($style) )";
        style = "bold red";
      };

      package.disabled = true;

      python = {
        format = "[$symbol$version]($style)([($virtualenv)]($style)) ";
        style = "yellow";
      };

      nix_shell = {
        format = "[(nix)]($style) ";
        style = "blue";
      };

      character = {
        success_symbol = "[→](bold green) ";
        error_symbol = "[→](bold red) ";
      };
    };
  };

  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
    defaultCommand = "fd --type f --hidden --follow --exclude .git";
    fileWidget.command = "fd --type f --hidden --follow --exclude .git";
    changeDirWidget.command = "fd --type d --hidden --follow --exclude .git";
  };

  programs.direnv = {
    enable = true;
    enableZshIntegration = true;
    nix-direnv.enable = true;
    config.global.hide_env_diff = true;
    stdlib = ''
      # Automatically load untracked per-project overrides when present
      source_env_if_exists .envrc.local
    '';
  };

  programs.ghostty = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    enable = true;
    package = null; # Install Ghostty.app normally (e.g. brew install --cask ghostty or ghostty.org)
    themes = {
      homebrew-big = {
        background = "#000000";
        foreground = "#28fe14";
        bold-color = "#00ff00";
        cursor-color = "#38fe27";
        cursor-text = "#000000";
        selection-background = "#060097";
        selection-foreground = "cell-foreground";
        palette = [
          "0=#000000"
          "1=#990000"
          "2=#00a600"
          "3=#999900"
          "4=#5c9cff"
          "5=#b200b2"
          "6=#00a6b2"
          "7=#bfbfbf"
          "8=#666666"
          "9=#e50000"
          "10=#00d900"
          "11=#e5e500"
          "12=#8ec5ff"
          "13=#e500e5"
          "14=#00e5e5"
          "15=#e5e5e5"
        ];
      };
    };
    settings = {
      theme = "homebrew-big";
      font-family = "FiraCode Nerd Font Mono";
      font-size = 18;
      font-thicken = true;
      cursor-style = "block";
      cursor-style-blink = true;
      shell-integration-features = "no-cursor";
      window-width = 126;
      window-height = 34;
      macos-option-as-alt = true;
      scrollback-limit = 50000000;
    };
  };

  programs.tmux = {
    enable = true;
    prefix = "C-o";
    terminal = "tmux-256color";
    escapeTime = 10;
    historyLimit = 50000;
    baseIndex = 0;
    mouse = true;
    keyMode = "emacs";
    extraConfig = ''
      # --- GNU Screen muscle memory (with ^O prefix) ---
      # ^O ^O switches to last window; ^O o sends literal ^O (matches Screen's `escape ^Oo`)
      bind C-o last-window
      bind o send-prefix

      # Window management (Screen equivalents)
      bind c new-window -c "#{pane_current_path}"
      bind Space next-window
      bind BSpace previous-window
      bind '"' choose-tree -Zw
      bind t command-prompt -I "#W" "rename-window '%%'"
      bind A command-prompt -I "#W" "rename-window '%%'"
      bind k confirm-before -p "kill-window #W? (y/n)" kill-window

      # Copy / scrollback mode & clipboard (Screen equivalents)
      bind Escape copy-mode
      ${lib.optionalString pkgs.stdenv.hostPlatform.isDarwin ''
      bind y run-shell "tmux save-buffer - | pbcopy" \; display-message "Copied tmux buffer to clipboard"
      ''}

      # Pane splitting & navigation (Screen equivalents)
      bind S split-window -v -c "#{pane_current_path}"
      bind | split-window -h -c "#{pane_current_path}"
      bind Tab select-pane -t :.+
      bind X kill-pane
      bind Q kill-pane -a

      # Reload config
      bind r source-file ~/.config/tmux/tmux.conf \; display-message "tmux config reloaded"

      # --- Modern terminal features (Ghostty gets RGB/sync/clipboard; Terminal.app stays 256-color) ---
      set -as terminal-features ",xterm-ghostty:RGB:clipboard:sync:hyperlinks:usstyle"
      set -as terminal-features ",ghostty:RGB:clipboard:sync:hyperlinks:usstyle"
      set -as terminal-features ",xterm-kitty:RGB:clipboard:sync:hyperlinks:usstyle"
      set -as terminal-features ",alacritty:RGB:clipboard:sync:hyperlinks:usstyle"
      set -as terminal-features ",wezterm:RGB:clipboard:sync:hyperlinks:usstyle"
      set -s set-clipboard on
      set -g allow-passthrough on
      set -g focus-events on
      set -ga update-environment " COLORTERM TERM_PROGRAM"

      # --- Status bar (matches ~/.screenrc caption, readable on black) ---
      set -g automatic-rename off
      set -g status-style "bg=black,fg=white"
      set -g window-status-format " #I #W "
      set -g window-status-current-style "bg=colour24,fg=white,bold"
      set -g window-status-current-format " #I #W "
      set -g status-left ""
      set -g status-right "@#H - %Y-%m-%d "
    '';
  };

  programs.git = {
    enable = true;
    lfs.enable = true;
    settings = {
      user = {
        name = "Aaron McMillin";
        email = "github@aaron.mcmillinclan.org";
      };
      push.default = "current";
      color.ui = true;
      core.pager = "less -FRXS";
      merge.tool = "vimdiff";
      init.defaultBranch = "main";
      rerere.enabled = true;
      safe.directory = "/Users/Shared/dotfiles";
      alias = {
        dif = "diff";
        pr = "pull --rebase";
        fu = "push --force-with-lease -u";
        lc = "log ORIG_HEAD.. --stat --no-merges";
        st = "status";
        unpushed = "log --branches --not --remotes --simplify-by-decoration --decorate --oneline --graph";
        lg = "log --color --graph --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold blue)<%an>%Creset' --abbrev-commit";
        co = "!f() { git show-ref --verify --quiet refs/heads/\"$1\" && git checkout \"$1\" || git checkout -b \"$1\"; }; f";
      };
    };
  };

  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
    settings = {
      git_protocol = "https";
    };
  };

  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
    extraPackages = with pkgs; [
      basedpyright
    ];
    plugins = with pkgs.vimPlugins; [
      nvim-surround
      fzf-lua
      nvim-lspconfig
      blink-cmp
      (nvim-treesitter.withPlugins (p: [
        p.bash
        p.dockerfile
        p.hcl
        p.javascript
        p.json
        p.lua
        p.markdown
        p.nix
        p.python
        p.sql
        p.terraform
        p.toml
        p.tsx
        p.typescript
        p.yaml
      ]))
    ];
    initLua = builtins.readFile ./nix/nvim/init.lua;
  };
}
