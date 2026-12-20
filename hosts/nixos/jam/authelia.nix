{ config, lib, ... }:

let
  usersFile = "/var/lib/authelia-main/users_database.yml";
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
  };

  services.restic.backups.pantry.paths = [ usersFile ];
}
