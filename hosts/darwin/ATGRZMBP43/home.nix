{ config, pkgs, ... }:

let
  configDir = "$HOME/.config";
  # Keep the cached ARM64 QOwnNotes build until the main pin has a substitute.
  qownnotesPkgs = (builtins.getFlake "github:NixOS/nixpkgs/aa994752b26810444f71141fd14eb427c0748824?narHash=sha256-TlmpqH6o1ciXoNPdBIHY8RT2AiH9EOpE5wBr7PCz4eI%3D").legacyPackages.${pkgs.stdenv.hostPlatform.system};
in
{
  home = {
    username = "matthias.thym";
    stateVersion = "25.11";
  };

  imports = [
    ../../../home/modules/home-manager-applications-fix.nix
    ../../../home/bridge.nix
    ./packages.nix
  ];

  modules.home.darwinCommon = {
    enable = true;
    hostName = "ATGRZMBP43";
    defaultUser = "mathym";
    firefoxProfileDirectory = "recovered-iml5duog.cOKXLZF1";
    enableBitwarden = false;
    enableContainers = true;
    enableGhostty = true;
  };

  # Keep the recovered Firefox profile untouched in its original directory.
  modules.home.firefox.darwinNixProfile = "nix-trial.default";

  modules.home.gitlab-cli = {
    enable = true;
    directoryProfiles.enable = true;
    tui.enable = true;
  };
  modules.home.trash.retentionDays = 30;
  modules.home.qownnotes = {
    enable = true;
    package = qownnotesPkgs.qownnotes;
  };

  home.packages = [ pkgs.signal-desktop ];

  modules.home.firefox.settings = {
    "browser.nova.enabled" = false;
    "browser.toolbars.bookmarks.visibility" = "never";
  };

  modules.home.llm.piAgentSettingsOverride = {
    defaultProvider = "openai-codex";
    defaultModel = "gpt-6-luna";
    defaultThinkingLevel = "medium";
    scopedModels = [
      "gpt-5.6-luna"
      "gpt-5.6-sol"
      "gpt-5.6-terra"
    ];
  };

  programs.zsh.initContent = ''
    eval "$(/opt/homebrew/bin/brew shellenv)"
  '';
}
