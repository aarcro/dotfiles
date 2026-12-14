{ config, pkgs, lib, username, homeDirectory, ... }:

{
  home.username = username;
  home.homeDirectory = homeDirectory;
  home.stateVersion = "26.11";

  programs.home-manager.enable = true;

  # Core CLI packages & fonts (git-lfs via programs.git)
  home.packages = with pkgs; [
    screen
    ripgrep
    fd
    jq
    coreutils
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
    ".screenrc".source = ./home/.screenrc;
    ".dir_colors".source = ./home/.dir_colors;
    ".shell_common".source = ./home/.shell_common;
    ".bashrc".source = ./home/.bashrc;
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
