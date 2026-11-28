{ config, ... }:

{
  programs.fuse.userAllowOther = true;

  boot.supportedFilesystems = [ "cifs" ];

  # Manual mount for the pilot. A storage outage must not block Jam's boot.
  systemd.mounts = [
    {
      description = "Immich trial media on pantry";
      what = "//u725720-sub1.your-storagebox.de/u725720-sub1";
      where = "/mnt/immich";
      type = "cifs";
      options = "_netdev,rw,vers=3.1.1,seal,nosuid,nodev,noexec,uid=0,gid=0,file_mode=0600,dir_mode=0700,credentials=${config.sops.secrets.immich-smb-credentials.path}";
      requires = [ "sops-install-secrets.service" ];
      wants = [ "network-online.target" ];
      after = [ "network-online.target" "sops-install-secrets.service" ];
      mountConfig = {
        DirectoryMode = "0000";
        TimeoutSec = "30s";
      };
    }
  ];

  fileSystems = {
    "/" = {
      device = "/dev/disk/by-label/nixos";
      fsType = "btrfs";
    };
    "/boot" = {
      device = "/dev/disk/by-label/boot";
      fsType = "vfat";
    };
  };
}
