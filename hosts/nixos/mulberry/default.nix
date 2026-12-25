# Config for Raspberry Pi 3B
# Use this as /etc/nixos/configuration.nix for initial rebuild
# Board-specific installation notes can be found here:
# https://nixos.wiki/wiki/NixOS_on_ARM/Raspberry_Pi_3#Board-specific_installation_notes

{ config, pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./mounts.nix
    # Disable this before installing with dotfiles flake
    # ./pre-flake.nix
    # Enable this before installing with dotfiles flake
    ../personal.nix
  ];

  home-manager.users.${config.user.name} = import ./home.nix;

  modules = {
    nix.atticCache = {
      enableClient = true;
      host = "purple-ts";
      port = 5129;
      # Set to your cache public key, e.g. "cache-name:BASE64"
      publicKey = "purple-cache:YdLJ8t36I3Kk7kdd6NsW84UK5bf2bDYctMuFk6d3vCw=";
    };
    # Temporarily disabled while purple is unavailable.
    # remoteBuilder = {
    #   enable = true;
    #   host = "purple";
    #   user = "builder";
    #   systems = [ "aarch64-linux" ];
    #   enableCheck = true;
    # };
    shell = {
      cli.enable = false;
      devenv.enable = false;
      devops.enable = false;
      gnupg.enable = true;
      taskell.enable = false;
      utilities.enable = true;
    };
    services = {
      ssh.enable = true;
    };
  };

  # Set stateVersion
  system.stateVersion = "23.11";

  environment.systemPackages = with pkgs; [
    # Includes commands like `vcgencmd` to measure temperature and CPU frequency
    libraspberrypi
  ];

  # Basic networking
  networking = {
    hostName = "mulberry";
    extraHosts = ''
      127.0.0.1 mulberry.local
    '';
    firewall.allowedTCPPorts = [ 22 ];
  };

  # Limit update size/frequency of rebuilds
  # Also preserve space on SD card
  # See https://mastodon.online/@nomeata/109915786344697931
  documentation.nixos.enable = false;

  # NixOS networking configuration
  networking = {
    networkmanager.enable = true;
    useDHCP = false;
  };
}
