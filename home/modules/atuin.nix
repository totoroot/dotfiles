{ config, options, pkgs, lib, ... }:

with lib;
with lib.my;
let
  cfg = config.modules.home.atuin;
  configDir = "${config.home.homeDirectory}/${config.modules.home.configSymlinks.destination}/atuin";
in
{
  options.modules.home.atuin = {
    enable = mkBoolOpt false;

    syncAddress = mkOption {
      type = types.nullOr types.str;
      default = null;
      description = "Optional Atuin sync server URL. Must use HTTPS.";
    };
  };

  imports = [ ./config-symlinks.nix ];

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.syncAddress == null || lib.hasPrefix "https://" cfg.syncAddress;
        message = "Atuin syncAddress must use HTTPS";
      }
    ];

    modules.home.configSymlinks.enable = true;
    modules.home.configSymlinks.force = true;
    # Newer Atuin versions can prefer ~/.atuin/config.toml over the managed link.
    home.sessionVariables.ATUIN_CONFIG_DIR = configDir;
    home.activation.ensureAtuinDir = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      mkdir -p "${configDir}"
    '';
    home.packages = with pkgs; [
      # Replacement for a shell history which records additional commands
      # context with optional encrypted synchronization between machines
      atuin
    ];

    modules.home.configSymlinks.entries = lib.optional (cfg.syncAddress == null) "atuin/config.toml";

    home.file = lib.mkIf (cfg.syncAddress != null) {
      "${config.modules.home.configSymlinks.destination}/atuin/config.toml".text =
        lib.replaceStrings
          [ "# sync_address = \"https://api.atuin.sh\"" ]
          [ "sync_address = \"${cfg.syncAddress}\"" ]
          (builtins.readFile ../../config/atuin/config.toml);
    };
  };
}
