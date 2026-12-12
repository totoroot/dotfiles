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
    enableContainers = true;
    enableGhostty = true;
  };

  modules.home.atuin.syncAddress = "https://atuin.thym.it";
  modules.home.gitlab-cli.enable = true;

}
