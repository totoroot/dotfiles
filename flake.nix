# flake.nix --- Where the journey to a declarative system starts
#
# Author:  Matthias Thym <git@thym.at>
# URL:     https://codeberg.org/totoroot/dotfiles
# License: MIT

# If you have no idea what flakes are and what they are used for, then do like I
# did and read up on it with the following resources:
# Flakes in NixOS wiki: https://nixos.wiki/wiki/Flakes
# Nix Flake in NixOS manual: https://nixos.org/manual/nix/stable/command-ref/new-cli/nix3-flake.html
# Examples for getting started: https://jdisaacs.com/blog/nixos-config/
# Article by tweag.io on Nix flakes: https://www.tweag.io/blog/2020-07-31-nixos-flakes/

{
  description = "My Personal NixOS, Linux and Darwin System Flake Configuration";

  inputs = {
    # All flake references used to build this NixOS setup. These are dependencies.

    # Nix packages
    nixos.url = "github:nixos/nixpkgs/nixos-unstable";
    # Separate pin for the exported overlay's alternate package set.
    nixos-unstable.url = "github:nixos/nixpkgs/nixos-unstable";
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";
    # PHP2Shell fixes, pending propagation to the unstable channels.
    nixpkgs-php.url = "github:NixOS/nixpkgs/c53532a938651ed45ebef072c8da6e74256e7072";
    # nixpkgs-fork.url = "github:totoroot/nixpkgs/master";

    # Nix hardware tweaks
    nixos-hardware.url = "github:nixos/nixos-hardware";

    # User space configuration, dotfile and package management
    home-manager = {
      url = "github:nix-community/home-manager/master";
    };

    # Darwin configuration and package managements
    darwin = {
      url = "github:lnl7/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };

    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };

    datadog-homebrew-pack = {
      url = "github:datadog-labs/homebrew-pack";
      flake = false;
    };

    # Secrets management
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Handy package from PR
    nixpkgs-handy = {
      url = "github:NixOS/nixpkgs/pull/507754/head";
    };

    # YES!!! https://lix.systems/
    lix = {
      # Get latest release with `get-releases https://git.lix.systems/lix-project/nixos-module | head -n1`
      url = "https://git.lix.systems/lix-project/nixos-module/archive/2.93.3-2.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # https://github.com/thefossguy/nixos-needsreboot
    nixos-needsreboot = {
      url = "github:thefossguy/nixos-needsreboot";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # KDE Plasma user settings
    # Add "inputs.plasma-manager.homeManagerModules.plasma-manager" to the home-manager.users.${user}.imports
    plasma-manager = {
      url = "github:pjones/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "nixpkgs";
    };

    rcat = {
      url = "git+https://codeberg.org/totoroot/rcat.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    adventurelog = {
      url = "git+https://codeberg.org/totoroot/adventurelog-flake.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    adventurelog-src = {
      url = "github:totoroot/AdventureLog";
      flake = false;
    };

    pgweb = {
      url = "git+https://codeberg.org/totoroot/pgweb-flake.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixos-mailserver = {
      url = "gitlab:simple-nixos-mailserver/nixos-mailserver";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    spliit = {
      url = "github:totoroot/spliit";
    };

  };

  outputs = inputs @ { self, nixos, nixos-unstable, nixpkgs, home-manager, darwin, nix-homebrew, homebrew-core, homebrew-cask, datadog-homebrew-pack, ... }:
    let
      system = "x86_64-linux";
      supportedSystems = [ "x86_64-linux" "aarch64-darwin" ];

      baseLib = nixos.lib;
      inherit (baseLib) attrValues;

      moduleLib = import ./lib/modules.nix {
        lib = baseLib;
        self.attrs = import ./lib/attrs.nix { lib = baseLib; self = { }; };
      };
      inherit (moduleLib) mapModules mapModulesRec;

      mkPkgs = pkgs: extraOverlays: targetSystem: import pkgs {
        system = targetSystem;
        # Allow the use of unfree software
        config.allowUnfree = true;
        overlays = extraOverlays;
      };
      nixosOverlays = map import [ ./overlays/gitlint.nix ./overlays/platformio.nix ];
      # Use different channels for installed packages for increased flexibility
      pkgs = mkPkgs nixos nixosOverlays system;
      unstable = mkPkgs nixos-unstable [ ] system;
      nixpkgs = mkPkgs nixpkgs [ ] system;

      lib = nixos.lib.extend
        (self: _super: { my = import ./lib { inherit pkgs inputs; lib = self; }; });
      hosts = import ./hosts/registry.nix;
    in
    {
      lib = lib.my;

      overlay =
        _final: _prev: {
          inherit unstable nixpkgs;
          # Add overlays for flakes
          user = self.packages.${system};
        };

      overlays =
        mapModules ./overlays import;

      packages =
        baseLib.genAttrs supportedSystems (sys:
          let
            pkgsFor = import nixos {
              system = sys;
              config.allowUnfree = true;
            };
          in
            mapModules ./packages (p: pkgsFor.callPackage p { })
        );

      apps =
        baseLib.genAttrs supportedSystems (sys:
          let
            pkgsFor = self.packages.${sys};
            nixpkgsFor = import nixos {
              system = sys;
              config.allowUnfree = true;
            };
          in
          {
            update-locked-inputs = {
              type = "app";
              program = "${nixpkgsFor.writeShellApplication {
                name = "update-locked-inputs";
                runtimeInputs = [ nixpkgsFor.nixVersions.stable nixpkgsFor.git ];
                text = ''
                  nix flake update
                  bin/check-fleet
                  git commit flake.lock -m "chore(flake): update locked inputs"
                '';
              }}/bin/update-locked-inputs";
            };
            beautiful-mermaid = {
              type = "app";
              program = "${pkgsFor.beautiful-mermaid}/bin/beautiful-mermaid";
            };
            beautiful-mermaid-ascii = {
              type = "app";
              program = "${pkgsFor.beautiful-mermaid}/bin/beautiful-mermaid-ascii";
            };
          }
        );

      handy = inputs.nixpkgs-handy.legacyPackages.${system}.handy;

      nixosModules =
        { dotfiles = import ./.; }
        // mapModulesRec ./modules import;

      darwinModules =
        mapModules ./hosts/darwin/modules import;

      devShells =
        baseLib.genAttrs supportedSystems (sys:
          let
            pkgsFor = import nixos {
              system = sys;
              config.allowUnfree = true;
            };
            nixBin =
              pkgsFor.writeShellScriptBin "nix" ''
                ${pkgsFor.nixVersions.stable}/bin/nix --option experimental-features "nix-command flakes" "$@"
              '';
          in
          {
            secrets = pkgsFor.mkShellNoCC {
              packages = with pkgsFor; [ age bitwarden-cli jq openssh sops ];
            };

            default = pkgsFor.mkShell {
              buildInputs = with pkgsFor; [
                git
                gnupg
                nix-zsh-completions
                deadnix
                mdl
                nixpkgs-fmt
                prek
                shellcheck
                nixfmt
                ripgrep
                fd
                jq
                curl
                nixBin
              ];
              shellHook = ''
                export DOTFILES="$(pwd)"
                export PATH="$DOTFILES/bin:$PATH"
              '';
            };
          });

      # Configuration for NixOS hosts
      nixosConfigurations =
        builtins.mapAttrs (_: host:
          let
            hostSystem = host.system or system;
            hostPkgs = if hostSystem == system then pkgs else mkPkgs nixos nixosOverlays hostSystem;
          in
          lib.my.mkNixosHost host.path {
            system = hostSystem;
            pkgs = hostPkgs;
            extraModules = [
              inputs.sops-nix.nixosModules.sops
              inputs.spliit.nixosModules.default
            ];
          }) hosts.nixosConfigurations;

      # Configuration for macOS using Nix, nix-darwin and home-manager
      darwinConfigurations =
        builtins.mapAttrs (_: host: lib.my.mkDarwinHost host.path {
          system = "aarch64-darwin";
          useGlobalPkgs = false;
          includeDotfilesModule = false;
          pkgs = import inputs.nixpkgs {
            system = "aarch64-darwin";
            config.allowUnfree = true;
            overlays = [
              self.overlay
              self.overlays.darwin-patches
            ];
          };
        }) hosts.darwinConfigurations;

      # Configuration for generic Linux distros using Nix and home-manager
      homeConfigurations = (
        import ./hosts/linux {
          inherit lib inputs home-manager;
          nixpkgs = inputs.nixpkgs;
        }
      );
    };
}
