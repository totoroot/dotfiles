{ config, options, lib, pkgs, ... }:

with lib;
with lib.my;
let
  cfg = config.modules.home.qownnotes;
in
{
  options.modules.home.qownnotes = {
    enable = mkBoolOpt false;
    package = lib.mkPackageOption pkgs "qownnotes" { };
  };

  config = mkIf cfg.enable {
    home.packages = [
      # QOwnNotes - Plain-text file markdown note taking with Nextcloud integration
      cfg.package
    ];
  };
}
