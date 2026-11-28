# Immich storage trial on Jam

The writable `immich-trial` subaccount on [`pantry`](pantry.md) is separate from `jam-restic`. This stage only defines a manual mount at `/mnt/immich`. It does not install or start Immich, change PostgreSQL, or add an nginx endpoint. Keep trial files disposable and small. `pantry` still needs space for Jam's backups, and this trial is not an independent backup of its own media.

## Provision and activate

On Jam, add the following multiline value to the existing `secrets/jam.yaml` with `sops edit`. Use the password for the subaccount from Vaultwarden, not the main account's password. Do not deploy the placeholder.

```yaml
IMMICH_SMB_CREDENTIALS: |
  username=u725720-sub1
  password=REPLACE_WITH_SUBACCOUNT_PASSWORD
```

The key must exist before building the change. Use a checkout without unrelated changes for activation. The credentials file is root-only. The mount requires SMB 3.1.1 and `seal` for encryption. Do not remove `seal` to troubleshoot. The unit is not pulled in at boot.

## Verify the share before installing Immich

After an approved activation, on Jam:

```sh
sudo systemctl start mnt-immich.mount
findmnt --mountpoint /mnt/immich --output TARGET,SOURCE,FSTYPE,OPTIONS
sudo df -h /mnt/immich
```

Check for the expected subaccount share, `cifs`, `rw`, `vers=3.1.1`, and `seal`. Confirm backup headroom before writing anything. Then run a disposable write, rename, and read-back test:

```sh
sudo bash -eu <<'TEST'
expected=//u725720-sub1.your-storagebox.de/u725720-sub1
[[ $(findmnt -n -M /mnt/immich -o SOURCE,FSTYPE) == "$expected cifs" ]]
dir=$(mktemp -d /mnt/immich/.jam-trial.XXXXXX)
trap 'rm -f -- "$dir/original" "$dir/renamed"; rmdir -- "$dir"' EXIT
printf 'Jam encrypted SMB trial\n' > "$dir/original"
mv -- "$dir/original" "$dir/renamed"
printf 'Jam encrypted SMB trial\n' | cmp - "$dir/renamed"
TEST
```

Stop the mount after the test with `sudo systemctl stop mnt-immich.mount`. If mounting fails, inspect `journalctl -u mnt-immich.mount -b` and check subaccount SMB and External reachability settings. Never share credentials in logs or chat.

The next stage must verify writes as the actual Immich service account and make the media mount a hard service dependency. Test a phone upload, video playback, and a storage interruption before adding family accounts. Do not use a live mount fallback that lets Immich write to Jam's root filesystem.
