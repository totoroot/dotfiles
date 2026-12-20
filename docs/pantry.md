# pantry: Hetzner Storage Box

`pantry` is a managed backup destination, not a host managed by Nix. See the [infrastructure inventory](inventory.md) for related resources and the [Jam backup and recovery runbook](jam-backups.md) for the Restic workflow and recovery status.

## Resource details

| Field | Value |
| --- | --- |
| Plan | BX11, 1 TB |
| Storage Box hostname | `u725720.your-storagebox.de` |
| Storage Box username | `u725720` |
| Location | Falkenstein, Germany (`eu-central`) |
| Labels | `purpose=backups`, `host=jam` |
| Restic repository | `sftp:u725720@u725720.your-storagebox.de:jam-restic` |
| Restic repository ID | `0403d19480` |

## Console setup

- **Access:** Enable External Reachability for clients outside Hetzner, including jam, and SSH support for SFTP on **port 23**. Jam uses its dedicated backup key and the same Restic repository as on port 22. The port-23 connection was tested from jam and negotiated hybrid post-quantum key exchange (`sntrup761x25519-sha512@openssh.com`); port 22 only offered classical key exchange. SMB and WebDAV are not required.
- **Snapshots:** Snapshot directory access is enabled. Automatic snapshots run daily at **04:00 UTC** with retention set to **eight**, leaving room for two manual snapshots. The BX11 console lists limits of 10 snapshots, 10 automatic snapshots, and 100 subaccounts. The [Immich trial subaccount](jam-immich-trial.md) is separate from the Restic repository but shares the box's capacity.
- **Protection:** Deletion protection is enabled for the box. Do not treat it as protection against deletion of individual repository files. Storage Box snapshots are separate from Restic snapshots and do not replace Restic retention or restore tests.
- **Client trust:** [`hosts/nixos/jam/backups.nix`](../hosts/nixos/jam/backups.nix) pins the port-23 Ed25519 host key, verified against [Hetzner's published fingerprints](https://docs.hetzner.com/storage/storage-box/general/#ssh-host-keys). The dedicated root-only SSH identity remains at `/var/lib/restic-jam/key`. Restic no longer uses `/var/lib/restic-jam/known_hosts`; remove only its Storage Box port-22 entry with `sudo ssh-keygen -R u725720.your-storagebox.de -f /var/lib/restic-jam/known_hosts`. Verify unexpected host-key changes before updating the declarative port-23 pin.

## Capacity and pricing

| Tier | Capacity | Monthly price before VAT |
| --- | ---: | ---: |
| BX11 | 1 TB | €3.20 |
| BX21 | 5 TB | €10.90 |
| BX31 | 10 TB | €20.80 |
| BX41 | 20 TB | €40.60 |

Prices were recorded at setup. Check the console before ordering or resizing. Rescaling keeps data in place. To downgrade, both storage usage and snapshot counts must fit the smaller plan.

References: [Hetzner Storage Box plans](https://www.hetzner.com/storage/storage-box/) and [Hetzner SFTP docs](https://docs.hetzner.com/storage/storage-box/access/access-sftp-scp/).
