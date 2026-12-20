{ config, lib, pkgs, ... }:

let
  usersFile = "/var/lib/authelia-main/users_database.yml";
  seedUsers = pkgs.writeShellScript "authelia-seed-users" ''
    set -euo pipefail
    umask 077
    users_file=${lib.escapeShellArg usersFile}
    if [[ -e "$users_file" || -L "$users_file" ]]; then
      test -f "$users_file" && test ! -L "$users_file" && test -w "$users_file"
      exit
    fi

    tmp=$(${pkgs.coreutils}/bin/mktemp -- "$users_file.XXXXXXXX")
    trap '${pkgs.coreutils}/bin/rm -f -- "$tmp"' EXIT
    ${pkgs.coreutils}/bin/cat -- ${lib.escapeShellArg config.sops.secrets.authelia-users-database.path} > "$tmp"
    test -s "$tmp"
    # Publish the complete file atomically, without replacing an existing file.
    ${pkgs.coreutils}/bin/ln -T -- "$tmp" "$users_file"
  '';
in
{
  modules.services.authelia.usersDatabaseFile = usersFile;

  services.authelia.instances.main.settings.notifier = lib.mkForce {
    smtp = {
      address = "smtp://127.0.0.1:25";
      sender = "Authelia <admin@thym.it>";
      identifier = config.mailserver.fqdn;
      startup_check_address = "admin@thym.it";
      # Only the unauthenticated loopback hop to Jam's own Postfix is plaintext.
      disable_require_tls = true;
      disable_starttls = true;
    };
  };

  systemd.services.authelia-main = {
    wants = [ "postfix.service" ];
    requires = [ "sops-install-secrets.service" ];
    after = [ "postfix.service" "sops-install-secrets.service" ];
    serviceConfig.ExecStartPre = lib.mkBefore [ "${seedUsers}" ];
  };

  services.restic.backups.pantry.paths = [ usersFile ];
}
