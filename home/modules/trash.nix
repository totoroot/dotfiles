{ config, options, lib, pkgs, ... }:

with lib;
with lib.my;
let cfg = config.modules.home.trash;
in {
  options.modules.home.trash = {
    enable = mkBoolOpt false;
    retentionDays = mkOption {
      type = types.nullOr types.ints.positive;
      default = null;
      description = "On macOS, purge entries older than this many days from the user's trash-cli directory. Null disables scheduled cleanup.";
    };
  };

  imports = [
    ./config-symlinks.nix
    ./zsh.nix
  ];

  config = mkIf cfg.enable {
    launchd.agents.trash-retention = mkIf (pkgs.stdenv.hostPlatform.isDarwin && cfg.retentionDays != null) {
      enable = true;
      config = {
        ProgramArguments = [
          "${pkgs.trash-cli}/bin/trash-empty"
          "-f"
          "--trash-dir"
          "${config.xdg.dataHome}/Trash"
          (toString cfg.retentionDays)
        ];
        StartCalendarInterval = [{ Hour = 12; Minute = 0; }];
        StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/trash-retention.log";
      };
    };

    home.packages = with pkgs; [
      # Command line trash / recycle bin utilities
      trash-cli
    ];

    modules.home.zsh.aliases = {
      rm = "trash-put";
      rst = "trash-restore";
      restore = "trash-list | fzf --multi | awk '{$1=$1;print}' | rev | cut -d ' ' -f1 | rev | xargs trash-restore";
      empty = "trash-empty";
    };
  };
}
