{
  description = "A very basic flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-26.11";
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";

    stylix.url = "github:danth/stylix/release-26.11";

    yanis = {
      url = "git+https://bitbucket.org/dirn-typo/yet-another-monochrome-icon-set.git";
      flake = false;
    };

    nixvim = {
      url = "github:nix-community/nixvim/nixos-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    auto-cpufreq = {
      url = "github:AdnanHodzic/auto-cpufreq";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko/latest";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    rust-overlay = {
      url = "github:oxalica/rust-overlay";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    lanzaboote = {
      url = "github:nix-community/lanzaboote";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        rust-overlay.follows = "rust-overlay";
      };
    };

    apple-fonts.url = "github:momo-p/apple-fonts.nix";

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    vesktop-dnd-inbox = {
      url = "github:momo-p/vesktop-dnd-inbox";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        systems.follows = "systems";
      };
    };

    agent-styles = {
      url = "github:momo-p/agent-styles";
      flake = false;
    };

    impeccable-flutter = {
      url = "github:momo-p/impeccable-flutter";
      flake = false;
    };

    # nixpkgs not followed so nix-gaming.cachix.org hits
    nix-gaming.url = "github:fufexan/nix-gaming";

    systems.url = "github:nix-systems/default-linux";
  };

  outputs = {
    self,
    nixpkgs,
    stylix,
    nixvim,
    home-manager,
    auto-cpufreq,
    disko,
    lanzaboote,
    apple-fonts,
    systems,
    ...
  } @ inputs: let
    inherit (self) outputs;

    forEachSystem = f: nixpkgs.lib.genAttrs (import systems) (system: f pkgsFor.${system});
    pkgsFor = nixpkgs.lib.genAttrs (import systems) (
      system:
        import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        }
    );
    isFreshInstall = builtins.pathExists ./.install;
    withSecureBootModules = modules: (
      modules
      ++ (nixpkgs.lib.optionals (!isFreshInstall) [
        lanzaboote.nixosModules.lanzaboote
        ./modules/lanzaboote.nix
      ])
    );
  in {
    formatter = forEachSystem (pkgs: pkgs.alejandra);

    apps = forEachSystem (pkgs: rec {
      update = {
        type = "app";
        program = nixpkgs.lib.getExe (pkgs.writeShellApplication {
          name = "update";
          runtimeInputs = with pkgs; [git nix];
          text = ''
            nix flake update --flake "$(git rev-parse --show-toplevel)"
            ${update-claude.program}
          '';
        });
      };

      update-claude = {
        type = "app";
        program = nixpkgs.lib.getExe (pkgs.writeShellApplication {
          name = "update-claude";
          runtimeInputs = with pkgs; [curl git];
          text = ''
            base=https://downloads.claude.ai/claude-code-releases
            version=$(curl -fsSL "$base/latest")
            curl -fsSL "$base/$version/manifest.zst.json" \
              -o "$(git rev-parse --show-toplevel)/home-manager/editor/ignore/claude-manifest.zst.json"
            echo "claude-code manifest set to $version"
          '';
        });
      };
    });

    nixosConfigurations = {
      nagato = nixpkgs.lib.nixosSystem {
        modules = withSecureBootModules [
          ./hosts/nagato
          disko.nixosModules.disko
        ];
        specialArgs = {
          inherit inputs outputs isFreshInstall;
          username = "momo_p";
        };
      };

      scarlet = nixpkgs.lib.nixosSystem {
        modules = [
          ./hosts/scarlet
          disko.nixosModules.disko
        ];
        specialArgs = {
          inherit inputs outputs isFreshInstall;
          username = "flandre";
        };
      };

      sajou = nixpkgs.lib.nixosSystem {
        modules = [
          ./hosts/sajou
          disko.nixosModules.disko
        ];
        specialArgs = {
          inherit inputs outputs isFreshInstall;
          username = "yukimi";
        };
      };

      nitori = nixpkgs.lib.nixosSystem {
        modules = [
          ./hosts/nitori
          disko.nixosModules.disko
        ];
        specialArgs = {
          inherit inputs outputs isFreshInstall;
          username = "nitori";
        };
      };
    };
  };
}
