{ ... }:

{
  home = {
    username = "mathym";
    stateVersion = "25.11";
  };

  imports = [
    ../../../home/modules/home-manager-applications-fix.nix
    ../../../home/bridge.nix
    ./packages.nix
  ];

  modules.home.darwinCommon = {
    enable = true;
    defaultUser = "mathym";
    firefoxProfileDirectory = "thistle.default";
    enableContainers = true;
    enableGhostty = true;
  };

  programs.firefox.profiles.thistle = {
    id = 0;
    path = "thistle.default";
    isDefault = true;
  };

  modules.home.atuin.syncAddress = "https://atuin.thym.it";
  modules.home.gitlab-cli.enable = true;

}
