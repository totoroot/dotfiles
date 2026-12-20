# Immich storage trial on Jam

The writable `immich-trial` subaccount on [`pantry`](pantry.md) is separate from `jam-restic`. The initial mount-only stage tested encrypted SMB, writing, renaming, and reading back a disposable file. The application pilot uses that same mount. Keep trial files disposable and small. `pantry` still needs space for Jam's backups, and it is not an independent backup of the trial media.

## Provision and activate

On Jam, add the following multiline value to the existing `secrets/jam.yaml` with `sops edit`. Use the password for the subaccount from Vaultwarden, not the main account's password. Do not deploy the placeholder.

```yaml
IMMICH_SMB_CREDENTIALS: |
  username=u725720-sub1
  password=REPLACE_WITH_SUBACCOUNT_PASSWORD
```

The key must exist before building the change. Use a checkout without unrelated changes for activation. The credentials file is root-only. The mount requires SMB 3.1.1 and `seal` for encryption. Do not remove `seal` to troubleshoot. It has no direct boot target but starts with Immich when the service is enabled.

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

For the mount-only test, stop the mount afterward with `sudo systemctl stop mnt-immich.mount`. If mounting fails, inspect `journalctl -u mnt-immich.mount -b` and check subaccount SMB and External reachability settings. Never share credentials in logs or chat.

## Private Immich pilot

The native NixOS module enables VectorChord and pgvector in Jam's existing PostgreSQL installation. This changes the shared PostgreSQL service configuration and can restart it. Before deploying, take and verify a fresh PostgreSQL dump and a Restic snapshot that includes it, review the activation diff, and schedule a maintenance window. The Immich media share is not in the current Restic inputs. If the mount-only test is still mounted, stop `mnt-immich.mount` before switching so the pilot starts with the new Immich ownership options. Check PostgreSQL, Nextcloud, and Gramps Web afterward. Leave the existing public photo endpoint unchanged.

Before switching, confirm the unmounted `/mnt/immich` directory is root-owned and mode `0000`. `DirectoryMode=0000` applies when systemd creates the mountpoint, but does not repair an existing directory. Immich stores media under `/mnt/immich/media` so the NixOS module's media-directory permissions cannot make the unmounted mountpoint writable.

Immich listens on `127.0.0.1:2283`. After activation, the `photos.thym.it` Nginx virtual host will terminate TLS and proxy to the loopback listener. DNS already points this hostname at Jam. The Immich UI and API use Immich authentication directly, without an Authelia forward-auth gate. First-admin signup is disabled because the pilot owner was created through the SSH tunnel. For a fresh database, enable setup only while the public proxy is disabled. Nginx allows 50 GB uploads, disables request buffering, and uses 600-second proxy timeouts. The Immich server is CPU capped during the pilot. Media, including generated media, goes to `/mnt/immich/media` on the share. PostgreSQL and Redis remain local.

Verify startup with `systemctl is-active mnt-immich.mount immich-server.service` and check the journal. Immich requires the mount and probes write access as its service user before starting. Upload disposable media through the tunnel, verify that it lands on the share, and test video playback. With a test session open, stop `mnt-immich.mount` and confirm Immich stops. Check `stat -c '%U:%G %a' /mnt/immich` reports `root:root 0` and `sudo -u immich test ! -w /mnt/immich` succeeds. Then start `immich-server.service` again and verify it remounts the share and serves the test files. A deliberate unmount does not prove how an in-flight upload behaves when the network drops. Test that separately before relying on mobile backups.

Do not put an interactive Authelia proxy gate in front of Immich's app API. For family access, use Immich's own authentication over HTTPS or configure Authelia as Immich's OpenID Connect provider. Test a real phone upload once a mobile-reachable pilot endpoint is in place.

## Local machine learning pilot

Immich sends image previews and search text to its machine-learning worker on `127.0.0.1:3003`. Nginx does not proxy to that port. The worker runs inference on Jam's CPU, not a cloud API. It may download model weights from Hugging Face when first used and caches them under `/var/cache/immich`. That download does not send library photos to the model host. Face groups and embeddings are application data in PostgreSQL, so protect database backups accordingly.

Face detection and grouping use Immich's default model. Smart Search, OCR and duplicate detection are off. The worker is capped at one CPU core of time, and face detection runs one job at a time. This does not cap worker memory. Monitor memory and responsiveness before running jobs over a large library.

The schedule opens at 02:30 Europe/Vienna, even if the Restic job is still running. At 05:29 it pauses face detection and recognition, gives active jobs up to 35 seconds to drain, and stops the worker. New uploads wait in the queues until the next window. Browsing, uploads and playback remain online. If an active job cannot finish before shutdown, check the queue for failures and retry missing items if needed. On the spring DST transition, when 02:30 does not occur, the window opens at 03:00.

Before building for deployment, create a dedicated API key under the pilot admin account with only `queue.read` and `queue.update` permissions. Save it in Vaultwarden and add it as `IMMICH_FACE_SCHEDULE_API_KEY` in Jam's existing `secrets/jam.yaml` following the [secret provisioning runbook](secret-provisioning.md). The scheduler reads it as a systemd credential and calls the API over loopback. Schedule the first activation during the overnight window so the queues do not briefly run before the first daytime pause.

After reviewing the dry activation and deploying, check the timer and its journal. During the night window, check that the worker listens only on loopback:

```sh
systemctl list-timers immich-face-schedule.timer
sudo journalctl -u immich-face-schedule.service -b -n 50 --no-pager
systemctl is-active immich-machine-learning.service immich-server.service
sudo ss -ltnp 'sport = :3003'
curl -fsS http://127.0.0.1:3003/ping
sudo journalctl -u immich-machine-learning.service -b -n 50 --no-pager
```

Upload a few disposable test images of the same consenting person during the day. Confirm the face queues are paused and the worker is inactive. After the night window opens, confirm the queues drain and the faces are grouped. Use `systemd-cgtop` while jobs run. The first job may be slower because of model downloads. After 05:30, verify the worker is inactive again and uploads and playback still work. Avoid a full reprocess until resource use is known and the media backup is restore-tested.
