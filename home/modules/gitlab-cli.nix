{ config, lib, pkgs, ... }:

with lib;
with lib.my;
let
  cfg = config.modules.home.gitlab-cli;
  # Upstream keys credentials by host, not by config directory or account.
  glab = pkgs.glab.overrideAttrs (old: {
    postPatch = (old.postPatch or "") + ''
      substituteInPlace internal/config/config.go \
        --replace-fail 'return "glab:" + hostname + ":" + key' \
          'if os.Getenv("DOTFILES_GLAB_PRIVATE") == "1" { return "glab-private:" + hostname + ":" + key }; return "glab:" + hostname + ":" + key' \
        --replace-fail 'func buildLegacyKeyringKey(hostname, key string) string {' \
          'func buildLegacyKeyringKey(hostname, key string) string { if os.Getenv("DOTFILES_GLAB_PRIVATE") == "1" { return "" }'
    '';
  });
  routedGlab = pkgs.writeShellScriptBin "glab" ''
    ${builtins.readFile ./glab-profile.sh}
    exec ${lib.getExe glab} "$@"
  '';
in
{
  options.modules.home.gitlab-cli = {
    enable = mkBoolOpt false;
    directoryProfiles.enable = mkEnableOption "directory-based routing for separate GitLab CLI accounts";
  };

  imports = [
    ./git.nix
  ];

  config = mkIf cfg.enable {
    home.packages = [
      (if cfg.directoryProfiles.enable then pkgs.symlinkJoin {
        name = "glab-with-profiles";
        paths = [ routedGlab glab ];
      } else pkgs.glab)
    ];
  };
}
