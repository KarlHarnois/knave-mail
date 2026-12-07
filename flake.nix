{
  description = "knave-mail, a fast keyboard-driven email client";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    knave = {
      url = "github:knave-lang/knave/v0.18.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    design-system = {
      url = "github:KarlHarnois/design-system";
      inputs.knave.follows = "knave";
    };
  };

  outputs =
    {
      self,
      knave,
      nixpkgs,
      design-system,
      ...
    }:
    let
      forEachSystem =
        build:
        nixpkgs.lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (
          system: build system nixpkgs.legacyPackages.${system}
        );
    in
    {
      packages = forEachSystem (
        system: pkgs: {
          default = pkgs.callPackage ./nix/package.nix {
            knave = knave.packages.${system}.default;
            designSystem = design-system.packages.${system}.default;
          };
        }
      );

      devShells = forEachSystem (
        system: pkgs:
        let
          knaveMail = self.packages.${system}.default;
        in
        {
          default = pkgs.mkShell {
            inputsFrom = [ knaveMail ];
            packages = [
              pkgs.clippy
              pkgs.rustfmt
              pkgs.xvfb-run
            ];
            DESIGN_SYSTEM = design-system.packages.${system}.default;
            LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath knaveMail.buildInputs;
          };
        }
      );
    };
}
