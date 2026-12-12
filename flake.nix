{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    # use when nixos-unstable is broken
    # nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvim = {
      url = "github:nix-community/nixvim";
      # If you are not running an unstable channel of nixpkgs, select the corresponding branch of nixvim.
      # url = "github:nix-community/nixvim/nixos-23.05";

      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs = inputs @ {
    self,
    flake-parts,
    nixpkgs,
    nixvim,
    treefmt-nix,
    ...
  }:
    flake-parts.lib.mkFlake {inherit inputs;} {
      imports = [
        inputs.treefmt-nix.flakeModule
      ];
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
        "x86_64-darwin"
      ];
      perSystem = {
        config,
        self',
        inputs',
        system,
        ...
      }: let
        # cmp-emoji has no upstream license, so nixpkgs marks it unfree;
        # copilot-lua depends on the unfree copilot-language-server.
        pkgs = import nixpkgs {
          inherit system;
          config.allowUnfreePredicate = pkg: builtins.elem (nixpkgs.lib.getName pkg) ["cmp-emoji" "copilot-language-server"];
        };
        nixvimLib = nixvim.lib.${system};
        nixvim' = nixvim.legacyPackages.${system};
        nixvimModule = {
          inherit pkgs;
          module = import ./config; # import the module directly
          # You can use `extraSpecialArgs` to pass additional arguments to your module files
          extraSpecialArgs = {
            # inherit (inputs) foo;
          };
        };
        nvim = nixvim'.makeNixvimWithModule nixvimModule;
      in {
        # `nix flake check` runs these, plus `treefmt` from treefmt-nix.
        checks = {
          # Starts `nvim --headless` and fails on any output, and on nixvim
          # warnings or assertions.
          default = nixvimLib.check.mkTestDerivationFromNixvimModule nixvimModule;

          # The configured neovim, as `nix run .` starts it.
          package = nvim;

          # `statix check`, the lint `just check` runs.
          statix =
            pkgs.runCommand "statix" {
              nativeBuildInputs = [pkgs.statix];
              src = pkgs.lib.fileset.toSource {
                root = ./.;
                fileset = pkgs.lib.fileset.fileFilter (file: file.hasExt "nix") ./.;
              };
            } ''
              statix check $src
              touch $out
            '';
        };

        packages = {
          # Lets you run `nix run .` to start nixvim
          default = nvim;
        };

        # Add your auto-formatters here.
        # cf. https://numtide.github.io/treefmt/
        treefmt.config = {
          projectRootFile = "flake.nix";
          programs = {
            alejandra.enable = true;
            just.enable = true;
            jsonfmt.enable = true;
            mdformat.enable = true;
            # prettier.enable = true;
            # rustfmt.enable = true;
            shfmt.enable = true;
            stylua.enable = true;
            yamlfmt.enable = true;
          };
        };

        devShells.default = pkgs.mkShell {
          inputsFrom = [
            config.treefmt.build.devShell
          ];
          nativeBuildInputs = with pkgs; [
            alejandra
            just
            statix
            nix-tree

            # so the shell doesn't get messed up
            bashInteractive
            bash-completion
          ];
        };
      };
    };
}
