# My NixVim Config

```bash
nix run .
```

Add to flake.nix:

```nix
{
    inputs = {
        ...
        
        nixvim = {
          url = "github:mikeslade/nixvim-config";
          inputs.nixpkgs.follows = "nixpkgs";
        };
    }

    outputs = inputs @ {
        nixvim,
        ...
    }:{
    ...
    }
}
```

Add to a host configuration.nix like so:

```nix
environment.systemPackages = with pkgs; [
    inputs.nixvim.packages.${system}.default
  ];
};
```

## Checks

`nix flake check -L` runs treefmt, `statix check`, the package build, and nixvim's own test, which starts `nvim --headless` and fails on any output or nixvim warning. Woodpecker runs it on every pull request (`.woodpecker.yaml`).
