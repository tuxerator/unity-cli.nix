{
  description = "Unity CLI package for Nix";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  };

  outputs =
    { nixpkgs, ... }:
    let
      systems = [ "x86_64-linux" ];

      overlay = final: prev: {
        unity-cli = final.callPackage ./unity-cli.nix { };
      };

      forEachSystem =
        f:
        nixpkgs.lib.genAttrs systems (
          system:
          f {
            inherit system;
            pkgs = import nixpkgs {
              inherit system;
              config.allowUnfree = true;
              overlays = [ overlay ];
            };
          }
        );
    in
    {
      overlays.default = overlay;

      packages = forEachSystem (
        { pkgs, ... }: {
          unity-cli = pkgs.unity-cli;
          # flake.nix — in the packages set (see flake.nix:34-39)
          unity-cli-shell = pkgs.buildFHSEnv (
            pkgs.unity-cli.passthru.args
            // {
              runScript = "bash";
            }
          );

          default = pkgs.unity-cli;
        }
      );

      # Keep `nix develop` / nix-direnv's `use flake` working.
      devShells = forEachSystem (
        { pkgs, ... }: {
          default = pkgs.mkShell { };
        }
      );
    };
}
