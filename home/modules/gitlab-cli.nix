{ config, options, lib, pkgs, ... }:

with lib;
with lib.my;
let
  cfg = config.modules.home.gitlab-cli;
in
{
  options.modules.home.gitlab-cli = {
    enable = mkBoolOpt false;
  };

  imports = [
    ./git.nix
  ];

  config = mkIf cfg.enable {
    home.packages = with pkgs; [
      # GitLab CLI tool bringing GitLab to your command line
      glab
    ];
  };
}
