{ config, lib, pkgs, ... }:

let
  storageBoxHost = "u725720.your-storagebox.de";
  storageBoxUser = "u725720";
  storageBoxKnownHosts = pkgs.writeText "pantry-known-hosts" ''
    [${storageBoxHost}]:23 ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIICf9svRenC/PLKIL9nk6K/pxQgoiFC41wTNvoIncOxs
  '';
  pantrySftp = pkgs.writeShellScript "restic-pantry-sftp" ''
    exec ${lib.getExe' pkgs.openssh "ssh"} -F /dev/null -T -p 23 \
      -i /var/lib/restic-jam/key \
      -oIdentitiesOnly=yes -oBatchMode=yes -oStrictHostKeyChecking=yes \
      -oUserKnownHostsFile=${storageBoxKnownHosts} -oGlobalKnownHostsFile=/dev/null \
      -s ${storageBoxUser}@${storageBoxHost} sftp
  '';
in
{
  services.postgresqlBackup = {
    enable = true;
    backupAll = true;
    startAt = [ ]; # The Restic job starts the dump before uploading.
  };

  services.restic.backups.pantry = {
    repository = "sftp:${storageBoxUser}@${storageBoxHost}:jam-restic";
    passwordFile = config.sops.secrets.restic-pantry-password.path;
    paths = [
      "/var/backup/postgresql/all.sql.gz"
      config.mailserver.storage.path
      config.services.nextcloud.datadir
      "/var/www"
      "/var/lib/vaultwarden"
      "/var/lib/wichtelwerkstatt"
      "/var/lib/windshift"
    ] ++ lib.optionals config.modules.services.gramps-web.postgresql.enable (
      # The SQL dump does not contain the tree metadata, media, or signing secret.
      map (name: "/var/lib/gramps-web-postgresql/${name}") [ "trees" "media" "secret" ]
    );
    extraOptions = [
      "sftp.command=${pantrySftp}"
    ];
    timerConfig = {
      OnCalendar = "*-*-* 02:15:00 Europe/Vienna";
      Persistent = true;
    };
  };

  # A failed dump prevents Restic from starting, so monitor the dump directly too.
  systemd.services.postgresqlBackup.onFailure = [ "restic-pantry-notify.service" ];

  systemd.services.restic-backups-pantry = {
    requires = [ "postgresqlBackup.service" "sops-install-secrets.service" ];
    after = [ "postgresqlBackup.service" "sops-install-secrets.service" ];
    onFailure = [ "restic-pantry-notify.service" ];
    # Queue the heartbeat only after a successful upload, without gating the backup on it.
    serviceConfig.ExecStartPost = "-${lib.getExe' config.systemd.package "systemctl"} --no-block start restic-pantry-heartbeat.service";
  };

  systemd.services.restic-pantry-notify = {
    description = "Send an ntfy alert for a failed jam backup";
    unitConfig.ConditionPathExists = "/var/secrets/restic-pantry-ntfy.curl";
    serviceConfig = {
      Type = "oneshot";
      DynamicUser = true;
      LoadCredential = "request:/var/secrets/restic-pantry-ntfy.curl";
      ExecStart = ''
        ${lib.getExe pkgs.curl} --disable --config %d/request --proto =https --fail --silent --show-error --output /dev/null --max-time 15 --retry 2 --retry-max-time 45 --header "Title: Jam backup failed" --data-binary "The PostgreSQL dump or Restic upload to pantry failed. Check the systemd journal on jam."
      '';
    };
  };

  systemd.services.restic-pantry-heartbeat = {
    description = "Report successful jam backup to an off-host monitor";
    unitConfig.ConditionPathExists = config.sops.secrets.restic-pantry-heartbeat-curl.path;
    serviceConfig = {
      Type = "oneshot";
      DynamicUser = true;
      LoadCredential = "request:${config.sops.secrets.restic-pantry-heartbeat-curl.path}";
      ExecStart = ''
        ${lib.getExe pkgs.curl} --disable --config %d/request --proto =https --fail --silent --show-error --output /dev/null --max-time 15 --retry 2 --retry-max-time 45
      '';
    };
  };
}
