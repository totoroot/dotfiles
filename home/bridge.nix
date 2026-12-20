{ lib, ... }:

{
  imports = [
    ../modules/editors
    ./modules/aerc.nix
    ./modules/atuin.nix
    ./modules/archive.nix
    ./modules/bitwarden.nix
    ./modules/borg.nix
    ./modules/config-symlinks.nix
    ./modules/duf.nix
    ./modules/modern-shell.nix
    ./modules/devenv.nix
    ./modules/direnv.nix
    ./modules/containers.nix
    ./modules/darwin-common.nix
    ./modules/fonts.nix
    ./modules/git.nix
    ./modules/ghostty.nix
    ./modules/gitlab-cli.nix
    ./modules/helix.nix
    ./modules/kitty.nix
    ./modules/kubernetes.nix
    ./modules/lf.nix
    ./modules/llm.nix
    ./modules/micro.nix
    ./modules/networking.nix
    ./modules/nushell.nix
    ./modules/pass.nix
    ./modules/qownnotes.nix
    ./modules/restic.nix
    ./modules/ssh-hosts.nix
    ./modules/sops.nix
    ./modules/trash.nix
    ./modules/unfree-packages.nix
    ./modules/viddy.nix
    ./modules/firefox.nix
    ./modules/zsh.nix
  ];

  modules.home.helix.enable = lib.mkDefault true;
}
