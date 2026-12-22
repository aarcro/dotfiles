{
  description = "Portable dotfiles and multi-user Home Manager configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, home-manager, ... }:
    let
      mkHome = {
        system,
        extraModules ? [ ],
      }:
        let
          username = builtins.getEnv "USER";
          homeDirectory = builtins.getEnv "HOME";
          localOverride = "${homeDirectory}/.config/home-manager/local.nix";
        in
        assert username != "" && homeDirectory != ""
          || throw "Run with --impure (or use `just switch`) so USER and HOME can be read from the environment.";
        home-manager.lib.homeManagerConfiguration {
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfreePredicate = pkg: builtins.elem (nixpkgs.lib.getName pkg) [
              "ngrok"
              "antigravity-cli"
              "claude-code"
            ];
          };
          extraSpecialArgs = {
            inherit system username homeDirectory;
          };
          modules =
            [ ./home.nix ]
            ++ nixpkgs.lib.optional (builtins.pathExists localOverride) localOverride
            ++ extraModules;
        };
    in
    {
      homeConfigurations = {
        "darwin-arm64" = mkHome { system = "aarch64-darwin"; };
        "darwin-x86_64" = mkHome { system = "x86_64-darwin"; };
        "linux-x86_64" = mkHome { system = "x86_64-linux"; };
        "linux-arm64" = mkHome { system = "aarch64-linux"; };
      };
    };
}
