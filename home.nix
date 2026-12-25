{ config, pkgs, lib, username, homeDirectory, ... }:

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
    screen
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
    antigravity-cli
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
    settings = {
      font-family = "FiraCode Nerd Font Mono";
      font-size = 14;
      background = "#000000";
      foreground = "#00ff00";
      cursor-color = "#00ff00";
      window-width = 165;
      window-height = 35;
      macos-option-as-alt = true;
      scrollback-limit = 100000;
    };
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
