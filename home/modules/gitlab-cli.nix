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
  selectedGlab = if cfg.directoryProfiles.enable then pkgs.symlinkJoin {
    name = "glab-with-profiles";
    paths = [ routedGlab glab ];
  } else pkgs.glab;
  glabTui = (pkgs.glab-tui.override { glab = selectedGlab; }).overrideAttrs (_: {
    # Tests mutate process-wide config environment variables.
    dontUseCargoParallelTests = true;
  });
in
{
  options.modules.home.gitlab-cli = {
    enable = mkBoolOpt false;
    directoryProfiles.enable = mkEnableOption "directory-based routing for separate GitLab CLI accounts";
    tui.enable = mkEnableOption "glab-tui using the configured GitLab CLI";
  };

  imports = [
    ./git.nix
  ];

  config = mkIf cfg.enable {
    xdg.configFile."glab-tui/config.toml" = mkIf cfg.tui.enable {
      text = ''
        theme_preset = "dracula"
      '';
    };

    home.packages = [ selectedGlab ] ++ optionals cfg.tui.enable [
      glabTui
      (pkgs.writeShellScriptBin "gt" ''
        exec ${lib.getExe glabTui} "$@"
      '')
    ];
  };
}
