{ config, inputs, lib, pkgs, ... }:

with lib;
with lib.my;
with inputs;
{
  imports =
    # I use home-manager to deploy files to $HOME; little else
    [ home-manager.nixosModules.home-manager
      inputs.sops-nix.nixosModules.sops
    ]
    # All my personal modules
    ++ (mapModulesRec' (toString ./modules) import);

  home-manager.sharedModules = [
    ./home/modules/direnv.nix
    { nixpkgs.overlays = [ (import ./overlays/gitlint.nix) ]; }
  ];

  # NixOS machines without a Home Manager Zsh configuration use the system hook.
  programs.zsh.interactiveShellInit = let
    homeConfig = config.home-manager.users.${config.user.name};
  in mkIf (!homeConfig.programs.zsh.enable) ''
    eval "$(${lib.getExe homeConfig.programs.direnv.package} hook zsh)"
  '';

  # Common config for all NixOS machines; and to ensure the flake operates
  # soundly
  environment.variables = {
    DOTFILES = dotFilesDir;
    # Configure nix and nixpkgs
    NIXPKGS_ALLOW_UNFREE = "1";
  };

  nix = {
    package = pkgs.lixPackageSets.stable.lix;
    extraOptions = "experimental-features = nix-command flakes";
    nixPath = [
      "nixpkgs=${nixos}"
      "home-manager=${home-manager}"
      "dotfiles=${dotFilesDir}"
    ];
    settings = {
      substituters = [
        "https://cache.nixos.org/"
        "https://nix-community.cachix.org"
      ];
      trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      ];
    };
    registry = {
      nixos.flake = nixos;
    };
    # useSandbox = true;
  };

  nixpkgs.overlays = [
    (import ./overlays/php-security.nix { inherit inputs; })
    (final: prev: {
      # Lix 2.95.4 removed this Meson option, but nixpkgs still passes it.
      lixPackageSets = prev.lixPackageSets // {
        stable = prev.lixPackageSets.stable.overrideScope (_: previous: {
          lix = previous.lix.overrideAttrs (old: lib.optionalAttrs (old.version == "2.95.4") {
            mesonFlags = lib.filter (flag: !(lib.hasPrefix "-Dmimalloc=" flag)) old.mesonFlags;
          });
        });
      };
      inherit (final.lixPackageSets.stable)
        nixpkgs-review
        nix-eval-jobs
        nix-fast-build
        colmena;
    })
  ];

  system = {
    stateVersion = mkDefault "25.11";
    configurationRevision = mkIf (self ? rev) self.rev;
    # Present information of what is being updated on nixos-rebuild
    activationScripts = {
      diff = {
        supportsDryActivation = true;
        # text = ''
        # if [[ -e /run/current-system ]]; then
        # ${pkgs.nix}/bin/nix store diff-closures /run/current-system "$systemConfig"
        # fi
        # '';
        text = ''
          if [[ -e /run/current-system ]]; then
            echo -e "\e[36mPackage version diffs:\e[0m"
            ${pkgs.nvd}/bin/nvd --nix-bin-dir=${pkgs.nix}/bin diff /run/current-system "$systemConfig"
          fi
        '';
      };
      # Disabled temporarily because nixos-needsreboot fails during activation
      # and breaks nixos-rebuild test/switch on violet.
      # needsreboot = {
      #   supportsDryActivation = true;
      #   text = ''
      #     if [[ -e /run/current-system ]]; then
      #       echo -e "\e[36mSystem changes requiring a reboot:\e[0m"
      #       /run/current-system/sw/bin/nixos-needsreboot
      #     fi
      #   '';
      # };
    };
  };

  ## Some reasonable, global defaults
  # This is here to appease 'nix flake check' for generic hosts with no
  # hardware-configuration.nix or fileSystem config.
  fileSystems."/".device = mkDefault "/dev/disk/by-label/nixos";

  boot = {
    # Use the latest kernel by default
    kernelPackages = mkDefault pkgs.linuxPackages_latest;
    loader = {
      systemd-boot = {
        enable = mkDefault true;
        configurationLimit = mkDefault 10;
        consoleMode = mkDefault "auto";
      };
      efi.canTouchEfiVariables = mkDefault true;
    };
  };

  # Let's you run AppImages directly binfmt and appimage-run
  # Available since NixOS 24.05
  # See https://nixos.wiki/wiki/Appimage for more information
  programs.appimage.binfmt = true;

  services = {
    # Start a systemd service for each incoming SSH connection
    openssh.startWhenNeeded = mkDefault true;
    # Enable periodic SSD TRIM to extend life of mounted SSDs
    fstrim.enable = mkDefault true;
  };

  # Do not start a sulogin shell if mounting a filesystem fails
  systemd.enableEmergencyMode = mkDefault false;

  systemd.services.NetworkManager-wait-online.enable = lib.mkForce false;

  security.polkit = {
    enable = true;
    adminIdentities = [
      "unix-group:wheel"
      "unix-group:admin"
    ];
  };

  # Just the bear necessities...
  environment.systemPackages = with pkgs; [
    cached-nix-shell
    coreutils
    git
    micro
    curl
    wget
    gnumake
    unzip
    ssh-to-age
    age
    sops
    # Needed for alternative diff activationScript
    nvd
    inputs.nixos-needsreboot.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
